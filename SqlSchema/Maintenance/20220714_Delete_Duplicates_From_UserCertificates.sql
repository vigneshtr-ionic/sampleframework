
Delete Duplicate_Certificates 
from 
(select ROW_NUMBER() over 
(partition by User_id,certificate_type,Certificate_Entity_id order by user_id) 
DuplicateCertificteCount,User_id,certificate_type,Certificate_Entity_id 
from User_Certificates 
where Certificate_Entity_id is NOT NULL )
Duplicate_Certificates 
where Duplicate_Certificates.DuplicateCertificteCount > 1

GO