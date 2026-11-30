CREATE ROLE shopee_writer AUTHORIZATION dbo;
GO
CREATE ROLE shopee_app AUTHORIZATION dbo;
GO
-- Never grant either role db_owner or db_datawriter. Do not combine the roles.
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO shopee_writer;
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO shopee_app;
GO
GRANT SELECT ON SCHEMA::dbo TO shopee_writer;
GRANT SELECT ON dbo.Product TO shopee_app;
GRANT SELECT ON dbo.Category TO shopee_app;
GRANT SELECT ON dbo.Shop TO shopee_app;
GO
GRANT EXECUTE, REFERENCES ON TYPE::dbo.OrderLineInput TO shopee_writer;
GRANT EXECUTE, REFERENCES ON TYPE::dbo.ProductImageInput TO shopee_writer;
GRANT EXECUTE, REFERENCES ON TYPE::dbo.ReturnLineInput TO shopee_writer;
GRANT EXECUTE, REFERENCES ON TYPE::dbo.ReturnApprovalInput TO shopee_writer;
GO
-- Explicit grants below. Helper procedures stay private; ownership chaining handles calls.
GRANT EXECUTE ON dbo.usp_CreateAccount TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateBuyerWithCart TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateSellerProfile TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetAccountStatus TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SaveAddress TO shopee_writer;
GRANT EXECUTE ON dbo.usp_DeleteAddress TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateShop TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetShopStatus TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateCategory TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetCategoryParent TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateProductBundle TO shopee_writer;
GRANT EXECUTE ON dbo.usp_ReplaceProductImages TO shopee_writer;
GRANT EXECUTE ON dbo.usp_UpdateProduct TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SaveVoucher TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetCartItem TO shopee_writer;
GRANT EXECUTE ON dbo.usp_PlaceOrder TO shopee_writer;
GRANT EXECUTE ON dbo.usp_TransitionOrder TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateCarrier TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetCarrierConfig TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreatePaymentAttempt TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetPaymentStatus TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateShipment TO shopee_writer;
GRANT EXECUTE ON dbo.usp_AppendShipmentEvent TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CorrectShipmentEvent TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateReview TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateReturnRequest TO shopee_writer;
GRANT EXECUTE ON dbo.usp_ApproveReturn TO shopee_writer;
GO
