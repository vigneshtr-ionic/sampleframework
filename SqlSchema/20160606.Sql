Alter Table Organization_Information Add Client_Segment NVARCHAR(150)
gO
update Organization_Information set Client_Segment = 'Online'
GO
ALTER TABLE Organization_Information Alter column Client_Segment Nvarchar(50) Not Null
GO