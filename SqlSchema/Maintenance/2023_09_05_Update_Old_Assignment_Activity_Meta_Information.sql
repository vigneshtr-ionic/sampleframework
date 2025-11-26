-- update metadata without evaluatorType only

update Activities
set Activity_Meta_information = JSON_MODIFY(Activity_Meta_information,'$.evaluatorType',0)
where Activity_Type_Id=2
and ISJSON(Activity_meta_information) > 0
and (JSON_VALUE(Activity_meta_information, '$.evaluatorType') IS NULL and
JSON_VALUE(Activity_meta_information, '$.isPassNeeded') IS  NOT NULL)

Go

----update remaining meta_data

update Activities
set Activity_Meta_information = JSON_MODIFY(
									JSON_MODIFY(
										JSON_MODIFY(
											JSON_MODIFY(
												JSON_MODIFY(
													JSON_MODIFY(
														Activity_Meta_information,
														'$.evaluatorType',0
													),'$.passPercentage',0
												),'$.isPassNeeded',cast(0 as bit)
											),'$.reattemptsAllowed',0
										),'$.isPassCriteriaEditable',cast(0 as bit)
									),'$.minEvaluatorCount',1
								)
where Activity_Type_Id=2
and ISJSON(Activity_meta_information) > 0
and JSON_VALUE(Activity_meta_information, '$.isPassNeeded') IS NULL

Go



