DECLARE @inactiveStatus INT = 2;
SELECT
    T.Team_Id AS teamId,
    T.Team_Type AS teamType,
    T.Team_Name AS teamName,
    T.Team_Description AS teamDescription,
    T.Team_Image_URL AS teamImageUrl,
    T.Created_By AS teamCreatedBy,
    Tm.Member_Id AS memberId,
    Tm.Member_Status AS memberStatus,
    T.Is_Disabled AS isDisabled,
    Tm.Member_Role AS memberRole,
    U.Profile_Pic AS profilePic,
    U.Display_Name AS displayName
FROM
    Teams T
    JOIN Team_members Tm ON T.Team_Id = Tm.Team_Id
    JOIN Users U ON U.User_id = Tm.Member_Id
WHERE
    ISJSON(T.Team_Metadata) = 1
    AND CAST(
        JSON_VAlUE(
            T.Team_Metadata,
            '$.applicableForContentAssignment'
        ) AS BIT
    ) = 0
    AND U.User_Status <> @inactiveStatus
ORDER BY
    T.Updated_On DESC