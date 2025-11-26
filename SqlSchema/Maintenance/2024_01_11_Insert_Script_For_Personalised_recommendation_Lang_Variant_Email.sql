DECLARE @arabicTranslatedRecommendationText NVARCHAR(MAX) = N'
[
    {
        "id": 1,
        "headerLbl": "التوصيات من البحث الخاص بك",
        "subHeaderLbl": "أعلى التوصيات بناء على بحثك"
    },
    {
        "id": 2,
        "headerLbl": "قم بتعزيز معرفتك حول الموضوع المفضل لديك",
        "subHeaderLbl": "أعلى التوصيات بناء على المواضيع التي تعجبك"
    },
    {
        "id": 4,
        "headerLbl": "الوحدات الشائعة في {term_skill_short_n}",
        "subHeaderLbl": "أعلى التوصيات بناءً على ما هو شائع في {term_skill_short_n}"
    },
    {
        "id": 5,
        "headerLbl": "قم بإستكشاف أحدث المحتوى التعليمي",
        "subHeaderLbl": "أعلى التوصيات بناءً على ما تمت إضافته حديثًا في {term_skill_short_n}"
    },
    {
        "id": 6,
        "headerLbl": "تعلم مع مديرك",
        "subHeaderLbl": "أعلى التوصيات بناء على ما يحب مديرك"
    },
    { 
        "id": 8,
        "headerLbl": "الوحدات الشائعة في {term_skill_short_n}",
        "subHeaderLbl": "أعلى التوصيات بناءً على ما هو شائع في {term_skill_short_n}"
    }
]';

DECLARE @LANDINGPAGE_CONFIG INT = 34; 

DECLARE @newRecommendationCategories NVARCHAR(MAX) = (
    SELECT 
        recoEngText.*,
        JSON_QUERY(CONCAT(N'{"ar":"', STRING_ESCAPE(JSON_QUERY(CONCAT(N'{"headerLbl":"', recoArbText.headerLbl, N'","subHeaderLbl":"', recoArbText.subHeaderLbl, N'"}')), 'json'), N'"}')) AS locale
    FROM Application_Settings AS appSet
    CROSS APPLY OPENJSON(JSON_VALUE(Setting_Value, '$.learnerLandingPage.default.recommendationCategories'))
    With(  
        id INT '$.id',
        [value] NVARCHAR(MAX) '$.value',
        iconCls NVARCHAR(MAX) '$.iconCls',
        headerLbl NVARCHAR(MAX) '$.headerLbl',
        subHeaderLbl NVARCHAR(MAX) '$.subHeaderLbl'
    ) AS recoEngText
    LEFT JOIN OPENJSON(@arabicTranslatedRecommendationText)
    WITH(
        id INT '$.id',
        headerLbl NVARCHAR(MAX) '$.headerLbl',
        subHeaderLbl NVARCHAR(MAX) '$.subHeaderLbl'
    ) AS recoArbText ON recoArbText.Id = recoEngText.id
    WHERE Setting_Id = @LANDINGPAGE_CONFIG
    FOR JSON PATH
);

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.recommendationCategories', @newRecommendationCategories)
WHERE Setting_Id = @LANDINGPAGE_CONFIG 

GO

DECLARE @PERSONALISED_RECO_EMAIL_TYPE_ID INT = 57;

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = @PERSONALISED_RECO_EMAIL_TYPE_ID and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(@PERSONALISED_RECO_EMAIL_TYPE_ID,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/CorpLearnerRecommendationEmail.html',
	N'توصيات التعلم الشخصية الخاصة بك',N'<table><tbody><tr><td style="font-weight:bold;padding-bottom:20px;font-size:16px;">مرحبًا {{learnerFirstName}} {{learnerLastName}}! هل كنت تعلم؟</td></tr><tr><td>نحن نلاحظ باستمرار اهتماماتك وبعد تفكير متأني، نقدم لك توصياتنا.</td></tr></tbody></table>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END

GO