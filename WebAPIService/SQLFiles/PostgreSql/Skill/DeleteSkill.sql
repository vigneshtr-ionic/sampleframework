DROP TABLE IF EXISTS temp_skill_result;
DROP TABLE IF EXISTS temp_buzz_posts_result;
DROP TABLE IF EXISTS temp_program_type_result;

CREATE TEMP TABLE temp_skill_result 
(
    Skill_Name TEXT
) ON COMMIT DROP;
CREATE TEMP TABLE temp_buzz_posts_result 
(
    BuzzPost_Id INTEGER
) ON COMMIT DROP;
CREATE TEMP TABLE temp_program_type_result 
(
    Program_Type INTEGER
) ON COMMIT DROP;

DROP TABLE IF EXISTS temp_params;

CREATE TEMP TABLE temp_params
(
    skillId INT
) ON COMMIT DROP;

INSERT INTO temp_params (skillId)
VALUES (@skillId);

DO $$
DECLARE
    skillId INT := (select skillId from temp_params);
    specificContext INT := 3;
BEGIN
    INSERT INTO temp_skill_result (Skill_Name)
	SELECT Skill_Name FROM Skills
	WHERE Skill_ID = skillId;

    INSERT INTO temp_buzz_posts_result (BuzzPost_Id)
	SELECT BuzzPost_Id FROM BuzzPosts
	WHERE BuzzPost_Share_Type = specificContext AND Buzz_Context_Id = skillId;

    INSERT INTO temp_program_type_result (Program_Type)
	SELECT Program_Type
	FROM Programs
	WHERE Program_Id = (SELECT Program_Id FROM Skills WHERE Skill_ID = skillId)
	LIMIT 1;

	DELETE FROM Skill_Topics 
    WHERE Skill_ID = skillId;

    DELETE FROM Learner_Skill_Analytics 
    WHERE Skill_ID = skillId;

    DELETE FROM Skill_Users_Mapping 
    WHERE Skill_ID = skillId;

    DELETE FROM UDFS_Mapping_Skill_Associations 
    WHERE Skill_ID = skillId;

    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'business_role_skills_mapping') THEN
        DELETE FROM Business_Role_Skills_Mapping 
        WHERE Skill_ID = skillId;
    END IF;

    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'coaching_skill_mapping') THEN
        DELETE FROM Coaching_Skill_Mapping 
        WHERE Skill_ID = skillId;
    END IF;

    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'user_skill_progress') THEN
        DELETE FROM User_Skill_Progress 
        WHERE Skill_ID = skillId;
    END IF;

    DELETE FROM Skills 
    WHERE Skill_ID = skillId;
END $$;

select Skill_Name from temp_skill_result;
select BuzzPost_Id from temp_buzz_posts_result;
select Program_Type from temp_program_type_result;
