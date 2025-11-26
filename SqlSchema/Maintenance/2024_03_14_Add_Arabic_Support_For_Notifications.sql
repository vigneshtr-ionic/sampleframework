UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم تعيينك لاكمال {term_mooc_module_1} ''{0}''.')
	ELSE 
	N'{"Notification_Text":{"ar":"لقد تم تعيينك لاكمال {term_mooc_module_1} ''{0}''."}}'
	END 
WHERE Notification_Type_Id = 39
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم ترشيحك للتقييم كمدير <b>{0}</b> for {1}')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك للتقييم كمدير <b>{0}</b> for {1}"}}'
	END
WHERE Notification_Type_Id = 44
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم ترشيحك للتقييم كزميل <b>{0}</b> for {1}')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك للتقييم كزميل <b>{0}</b> for {1}"}}'
	END
WHERE Notification_Type_Id = 45
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'لقد تم ترشيحك لتقييم المدير <b>{0}</b> for {1}')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك لتقييم المدير <b>{0}</b> for {1}"}}'
	END
WHERE Notification_Type_Id = 46
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'لقد تم ترشيحك للتقييم الذاتي <b>{0}</b>')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك للتقييم الذاتي <b>{0}</b>"}}'
	END
WHERE Notification_Type_Id = 47
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم اختيارك لمشاركة رأيك في الاستبيان ''{0}''')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم اختيارك لمشاركة رأيك في الاستبيان ''{0}''"}}'
	END
WHERE Notification_Type_Id = 48
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'تذكير لاكمال التقييم 360 - {0}.  تاريخ الانتهاء هو {1}.')
	ELSE 
		N'{"Notification_Text":{"ar":"تذكير لاكمال التقييم 360 - {0}.  تاريخ الانتهاء هو {1}."}}'
	END
WHERE Notification_Type_Id = 50
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'تذكير لإكمال التقييم 360 - {0}.')
	ELSE 
		N'{"Notification_Text":{"ar":"تذكير لإكمال التقييم 360 - {0}."}}'
	END
WHERE Notification_Type_Id = 51
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'تذكير لإكمال الاستبيان - {0}.  تاريخ الانتهاء هو {1}.')
	ELSE 
	N'{"Notification_Text":{"ar":"تذكير لإكمال الاستبيان - {0}.  تاريخ الانتهاء هو {1}."}}'
	END
WHERE Notification_Type_Id = 52
GO


UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'ال {term_mooc_module_1} ''{0}'' غير مكتمل، يرجى الإكمال')
	ELSE 
		N'{"Notification_Text":{"ar":"ال {term_mooc_module_1} ''{0}'' غير مكتمل، يرجى الإكمال"}}'
	END
WHERE Notification_Type_Id = 64
GO


UPDATE Constants_Notification_Types SET
	Locale_Settings = CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
		JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'{0} طلب التطوير المهني لهذه الوظيفة \"{1}\"')
	ELSE
		N'{"Notification_Text":{"ar":"{0} طلب التطوير المهني لهذه الوظيفة \"{1}\""}}'
	END
WHERE Notification_Type_Id = 79
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
		JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم قبول طلب التطوير المهني الخاص بك.')
	ELSE
		N'{"Notification_Text":{"ar":"لقد تم قبول طلب التطوير المهني الخاص بك."}}'
	END
WHERE Notification_Type_Id = 80
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم رفض طلب التطوير المهني الخاص بك.')
	ELSE
		N'{"Notification_Text":{"ar":"لقد تم رفض طلب التطوير المهني الخاص بك."}}'
	END
WHERE Notification_Type_Id = 81
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'المتعلم {0} قدم طلب تقييم من المدير. إضغط هنا لبدء التقييم.')
	ELSE
		N'{"Notification_Text":{"ar":"المتعلم {0} قدم طلب تقييم من المدير. إضغط هنا لبدء التقييم."}}'
	END
WHERE Notification_Type_Id = 84
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد أكمل مديرك تقييمك. يرجى مراجعة {term_skill_short_n} لمعرفة التقييم الجديد.')
	ELSE
		N'{"Notification_Text":{"ar":"لقد أكمل مديرك تقييمك. يرجى مراجعة {term_skill_short_n} لمعرفة التقييم الجديد."}}'
	END
WHERE Notification_Type_Id = 85
GO