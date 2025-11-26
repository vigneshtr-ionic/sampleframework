Update u set Rejected_On=GETUTCDATE(),Rejected_By=@rejectedBy,Reason_For_Rejection=@reason
from User_Approval u
inner join OPENJSON(@userIds) on value=u.User_Id