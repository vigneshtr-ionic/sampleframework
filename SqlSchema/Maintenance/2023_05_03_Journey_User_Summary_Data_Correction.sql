delete jus from Journey_User_Summary jus
left join Journey_Users ju
on ju.Journey_Id = jus.Journey_Id and ju.User_Id = jus.User_Id
where ju.User_Id is null