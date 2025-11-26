IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 55)
BEGIN
    SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
        (Notification_Type_Id, Notification_Type_Name, Notification_Text) 
        VALUES (55, 'RANK_BASED_BADGES_EARNED', 'Congratulations! You have risen to the position of {0} (Rank {1}) with a score of {2} in the {3} contest. Continue learning to stay ahead!');
    SET IDENTITY_INSERT Constants_Notification_Types OFF
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 56)
BEGIN
    SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
        (Notification_Type_Id, Notification_Type_Name, Notification_Text) 
        VALUES (56, 'RANK_BASED_BADGES_LOST', 'Sorry, you fell to the rank of {0} (Rank {1}) with a score of {2} in the {3} contest. Don''t give up. Learn continuously to move up in the ranks!');
    SET IDENTITY_INSERT Constants_Notification_Types OFF
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 57)
BEGIN
    SET IDENTITY_INSERT Constants_Notification_Types ON
        INSERT INTO Constants_Notification_Types
        (Notification_Type_Id, Notification_Type_Name, Notification_Text) 
        VALUES (57, 'EVENT_BASED_BADGES_EARNED', 'Congratulations! You have earned the {0} in the {1} contest! Wish you good luck to earn more badges every week!');
    SET IDENTITY_INSERT Constants_Notification_Types OFF
END
GO