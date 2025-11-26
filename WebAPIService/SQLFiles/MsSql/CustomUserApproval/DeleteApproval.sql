DELETE u
FROM User_Approval u
INNER JOIN OPENJSON(@userIds) AS j
    ON u.User_Id = j.value;
