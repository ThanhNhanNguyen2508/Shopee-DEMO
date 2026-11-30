CREATE TRIGGER dbo.trg_PaymentIntegrity ON dbo.PaymentAttempt
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.PaymentID=d.PaymentID WHERE i.PaymentID IS NULL)
        THROW 50114, 'R14: Payment attempts are retained for history.', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN inserted i ON i.PaymentID=d.PaymentID
        WHERE d.Status<>'PENDING' OR i.OrderID<>d.OrderID OR i.Method<>d.Method OR i.Amount<>d.Amount OR i.CreatedAt<>d.CreatedAt
        OR EXISTS (SELECT i.ExpiresAt EXCEPT SELECT d.ExpiresAt))
        THROW 50114, 'R14: Only pending payment attempts may change status; identity and amount are immutable.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID
        JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID
        WHERE i.Amount<>f.AmountPayable OR i.CreatedAt<o.CreatedAt OR (i.Method='COD' AND o.PaymentMode<>'COD') OR (i.Method<>'COD' AND o.PaymentMode<>'PREPAID_ONLINE'))
        THROW 50114, 'R07/R14: Payment amount, method or creation time does not match the order.', 1;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d ON d.PaymentID=i.PaymentID JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID
        WHERE d.PaymentID IS NULL AND (i.Status<>'PENDING' OR o.OrderStatus IN ('CANCELLED','EXPIRED') OR EXISTS (SELECT 1 FROM dbo.PaymentAttempt p WHERE p.OrderID=i.OrderID AND p.Status='SUCCESS' AND p.PaymentID<>i.PaymentID)))
        THROW 50114, 'R14: New attempts must be pending and cannot be added to paid or closed orders.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID
        WHERE i.Status='SUCCESS' AND (o.OrderStatus IN ('CANCELLED','EXPIRED') OR (i.Method='COD' AND (s.DeliveredAt IS NULL OR i.ConfirmedAt<s.DeliveredAt)) OR (i.Method<>'COD' AND s.CollectedAt IS NOT NULL AND i.ConfirmedAt>s.CollectedAt)))
        THROW 50107, 'R07: Payment success violates handover, delivery or order timing.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ShipmentEvent_Reconcile ON dbo.ShipmentEvent
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM deleted d WHERE d.EventStatus IN ('CREATED','COLLECTED','DELIVERED'))
        THROW 50108, 'R08: Creation and confirmed milestones cannot be edited or deleted.', 1;
    IF EXISTS (SELECT 1 FROM deleted) AND EXISTS (SELECT 1 FROM inserted)
    BEGIN
        IF EXISTS (SELECT ShipmentID,EventNo FROM inserted EXCEPT SELECT ShipmentID,EventNo FROM deleted)
           OR EXISTS (SELECT ShipmentID,EventNo FROM deleted EXCEPT SELECT ShipmentID,EventNo FROM inserted)
           OR EXISTS (SELECT 1 FROM inserted WHERE EventStatus IN ('CREATED','COLLECTED','DELIVERED'))
            THROW 50108, 'R08: Corrections cannot move events or introduce milestones.', 1;
    END;
    DECLARE @affected TABLE (ShipmentID INT PRIMARY KEY);
    INSERT @affected SELECT ShipmentID FROM inserted UNION SELECT ShipmentID FROM deleted;
    IF EXISTS (SELECT 1 FROM @affected a JOIN dbo.Shipment s ON s.ShipmentID=a.ShipmentID
        WHERE NOT EXISTS (SELECT 1 FROM dbo.ShipmentEvent e WHERE e.ShipmentID=a.ShipmentID AND e.EventNo=1 AND e.EventStatus='CREATED' AND e.EventTime=s.CreatedAt))
        THROW 50108, 'R08: Shipment must keep its first CREATED event.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID WHERE e.EventStatus='CREATED' AND e.EventNo<>1)
        THROW 50108, 'R08: CREATED is allowed only at event number one.', 1;
    IF EXISTS (SELECT 1 FROM (SELECT e.EventTime,LAG(e.EventTime) OVER(PARTITION BY e.ShipmentID ORDER BY e.EventNo) AS PreviousTime
               FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID) x WHERE x.EventTime<x.PreviousTime)
        THROW 50108, 'R08: Event time must not decrease as event number increases.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID WHERE e.EventStatus IN ('COLLECTED','DELIVERED') GROUP BY e.ShipmentID,e.EventStatus HAVING COUNT_BIG(*)>1)
        THROW 50108, 'R08: Each confirmed milestone may occur only once.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID
        WHERE e.EventStatus NOT IN ('CREATED','COLLECTED') AND NOT EXISTS (SELECT 1 FROM dbo.ShipmentEvent c WHERE c.ShipmentID=e.ShipmentID AND c.EventStatus='COLLECTED' AND c.EventNo<e.EventNo))
        THROW 50108, 'R08: Transit and delivery events require earlier collection.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID
        JOIN dbo.Shipment s ON s.ShipmentID=e.ShipmentID JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID
        WHERE e.EventStatus='COLLECTED' AND o.PaymentMode='PREPAID_ONLINE' AND NOT EXISTS
        (SELECT 1 FROM dbo.PaymentAttempt p WHERE p.OrderID=o.OrderID AND p.Status='SUCCESS' AND p.Method<>'COD' AND p.ConfirmedAt<=e.EventTime))
        THROW 50107, 'R07: Successful prepaid payment is required before collection.', 1;
    UPDATE s SET CurrentStatus=lastEvent.EventStatus,CollectedAt=m.CollectedAt,DeliveredAt=m.DeliveredAt
    FROM dbo.Shipment s JOIN @affected a ON a.ShipmentID=s.ShipmentID
    CROSS APPLY (SELECT TOP (1) e.EventStatus FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID ORDER BY e.EventNo DESC) lastEvent
    CROSS APPLY (SELECT MIN(CASE WHEN e.EventStatus='COLLECTED' THEN e.EventTime END) AS CollectedAt,
                        MIN(CASE WHEN e.EventStatus='DELIVERED' THEN e.EventTime END) AS DeliveredAt
                 FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID) m;
END;
GO
