Update Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.classroomGeoLocationRadius',250) WHERE Setting_Id = 42
GO