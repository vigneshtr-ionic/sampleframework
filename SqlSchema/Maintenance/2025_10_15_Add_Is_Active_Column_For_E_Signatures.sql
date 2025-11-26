IF NOT EXISTS (
    SELECT 1
    FROM sys.columns 
    WHERE Name = N'Is_Active'
      AND Object_ID = Object_ID(N'E_Signatures')
)
BEGIN
    ALTER TABLE E_Signatures
    ADD Is_Active BIT NOT NULL 
        CONSTRAINT DF_E_Signatures_Is_Active DEFAULT 1;
END

GO
