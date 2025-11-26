SELECT TOP 1
    CASE WHEN Mobile_Number = @mobileNumber THEN 1 ELSE 0 END AS MobileNumberExists,
    CASE WHEN Email = @email THEN 1 ELSE 0 END AS EmailExists
FROM Users
WHERE Mobile_Number = @mobileNumber
   OR Email = @email;