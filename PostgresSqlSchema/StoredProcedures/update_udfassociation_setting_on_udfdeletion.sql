CREATE OR REPLACE PROCEDURE update_udfassociation_setting_on_udfdeletion(
      p_fieldId INT
)
AS $$
DECLARE 
    v_appSettingId INT := 34;
    v_appJson JSONB;
    v_updatedJson JSONB;
BEGIN
    -- Fetch the JSONB setting value
    SELECT Setting_Value::JSONB INTO v_appJson
    FROM Application_Settings 
    WHERE Setting_Id = v_appSettingId;

    -- Check if the widgets field is an array
    IF jsonb_typeof(v_appJson -> 'learnerLandingPage' -> 'default' -> 'widgets') = 'array' THEN
        -- Drop the temporary table if it exists
        DROP TABLE IF EXISTS tmp_tblWidgets;

        -- Create a temporary table to store JSONB elements
        CREATE TEMP TABLE tmp_tblWidgets AS
        SELECT value::JSONB as widgetData
        FROM jsonb_array_elements(v_appJson -> 'learnerLandingPage' -> 'default' -> 'widgets');

        -- Update each widgetData to remove p_fieldId from udfAssociations
        UPDATE tmp_tblWidgets
        SET widgetData = jsonb_set(widgetData, '{udfAssociations}', 
                                   widgetData -> 'udfAssociations' #- ARRAY[p_fieldId::TEXT])
        WHERE widgetData -> 'udfAssociations' ? p_fieldId::TEXT;

        -- Aggregate the updated widgetData back into v_updatedJson
        SELECT jsonb_agg(widgetData) INTO v_updatedJson FROM tmp_tblWidgets;

        -- Update the Application_Settings with the modified widgets array
        UPDATE Application_Settings
        SET Setting_Value = jsonb_set(v_appJson, '{learnerLandingPage,default,widgets}', v_updatedJson)
        WHERE Setting_Id = v_appSettingId;
    END IF;

    RETURN;
END;
$$ LANGUAGE plpgsql;