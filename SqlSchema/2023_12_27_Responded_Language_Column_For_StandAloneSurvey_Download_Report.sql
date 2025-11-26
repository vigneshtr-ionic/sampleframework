if COL_LENGTH('Evaluation_Audiences','Responded_Language') is NULL
 BEGIN
  ALTER Table Evaluation_Audiences add Responded_Language nvarchar(50)
 END


if COL_LENGTH('Evaluation_Audiences_Deleted','Responded_Language') is NULL
 BEGIN
  ALTER Table Evaluation_Audiences_Deleted add Responded_Language nvarchar(50)
 END
Go