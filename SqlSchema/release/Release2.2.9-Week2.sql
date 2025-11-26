-- New column in  Locale_Settings in Constants_Email_Types
IF COL_LENGTH('Constants_Email_Types', 'Locale_Settings') IS  NULL
BEGIN
	ALTER TABLE dbo.Constants_Email_Types ADD Locale_Settings nvarchar(MAX) NULL
END	
GO

-- Updating Locale_Settings in Constants_Email_Types, with Indonesian test data
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Seorang pengguna telah ditambahkan ke {term_skill_short_1}","th":""}}' WHERE Email_Type_Id=1
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_selfpaced_module_1} telah dipublikasikan ke {term_learner_*}","th":""}}' WHERE Email_Type_Id=2
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_learner_*} diundang ke {term_live_module_1}","th":""}}' WHERE Email_Type_Id=3
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Seorang presenter memulai {term_live_module_1}","th":""}}' WHERE Email_Type_Id=4
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Akun pengguna telah dibuat untuk mereka","th":""}}' WHERE Email_Type_Id=5
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Tidak ingat kata sandi","th":""}}' WHERE Email_Type_Id=6
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"","th":""}}' WHERE Email_Type_Id=7
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"","th":""}}' WHERE Email_Type_Id=8
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"","th":""}}' WHERE Email_Type_Id=9
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"","th":""}}' WHERE Email_Type_Id=10
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"","th":""}}' WHERE Email_Type_Id=11
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"","th":""}}' WHERE Email_Type_Id=12
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"","th":""}}' WHERE Email_Type_Id=13
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Kode Verifikasi untuk pendaftaran mandiri dipicu","th":"รหัสยืนยันสำหรับการสมัครใช้งานด้วยตนเองจะถูกเรียกใช้"}}' WHERE Email_Type_Id=14
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_learner_1} mendaftar sendiri untuk {term_classroom_module_1}","th":""}}' WHERE Email_Type_Id=15
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ia telah ditambahkan sebagai peserta ke {term_classroom_module_1}","th":""}}' WHERE Email_Type_Id=16
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Status pendaftarannya di {term_classroom_module_1} diubah oleh {term_skillmaster_1}","th":""}}' WHERE Email_Type_Id=17
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Seorang pengguna telah memicu permintaan untuk nama pengguna yang dilupakan untuk login.","th":""}}' WHERE Email_Type_Id=18
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Seorang pengguna telah memicu permintaan untuk kata sandi yang dilupakan untuk login.","th":""}}' WHERE Email_Type_Id=19
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Seorang Pengguna dipilih untuk menyajikan {term_live_module_1}","th":""}}' WHERE Email_Type_Id=20
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Mereka diundang untuk memoderasi {term_live_module_1}","th":""}}' WHERE Email_Type_Id=21
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ia mendaftarkan diri untuk {term_classroom_module_1} sebagai peserta yang dikonfirmasi","th":""}}' WHERE Email_Type_Id=22
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ia mendaftarkan diri untuk {term_classroom_module_1} sebagai peserta daftar tunggu","th":""}}' WHERE Email_Type_Id=23
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Kumpulan {term_classroom_module_1} baru telah dibuat","th":""}}' WHERE Email_Type_Id=24
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Tempat terbuka di batch {term_classroom_module_1} yang sudah ada di mana ia terdaftar dalam daftar tunggu","th":""}}' WHERE Email_Type_Id=25
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Kumpulan {term_classroom_module_1} yang ada dihapus","th":""}}' WHERE Email_Type_Id=26
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Kumpulan {term_classroom_module_1} yang ada diperbarui","th":""}}' WHERE Email_Type_Id=27
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ia ditambahkan sebagai Instruktur untuk {term_classroom_module_1}","th":""}}' WHERE Email_Type_Id=28
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Kumpulan {term_classroom_module_1} yang ada diperbarui untuk Pelatih","th":""}}' WHERE Email_Type_Id=29
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Kumpulan {term_classroom_module_1} yang ada dihapus untuk Pelatih","th":""}}' WHERE Email_Type_Id=30
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_classroom_module_1} baru telah diterbitkan di bawah {term_skill_short_1}","th":""}}' WHERE Email_Type_Id=31
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_module_n} sudah jatuh tempo / akan datang","th":""}}' WHERE Email_Type_Id=32
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Pengingat {term_module_1} berkala siap dikirim","th":""}}' WHERE Email_Type_Id=33
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_classroom_module_1} baru telah diterbitkan untuk Nominasi","th":""}}' WHERE Email_Type_Id=34
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ketika dia mencalonkan diri untuk batch {term_classroom_module_1} di masa depan","th":""}}' WHERE Email_Type_Id=35
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Tempat terbuka di batch {term_classroom_module_1} yang ada yang telah dinominasikannya","th":""}}' WHERE Email_Type_Id=36
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_learner_n} diperbarui ke {term_live_module_1}","th":""}}' WHERE Email_Type_Id=37
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_live_module_1} yang ada diperbarui untuk presenter","th":""}}' WHERE Email_Type_Id=38
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_live_module_1} yang ada diperbarui untuk moderator","th":""}}' WHERE Email_Type_Id=39
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_live_module_1} yang ada dibatalkan.","th":""}}' WHERE Email_Type_Id=40
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_live_module_1} yang ada dibatalkan untuk presenter","th":""}}' WHERE Email_Type_Id=41
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_live_module_1} yang ada dibatalkan untuk moderator","th":""}}' WHERE Email_Type_Id=42
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ketika {term_learner_1} dihapus dari batch {term_classroom_module_1}","th":""}}' WHERE Email_Type_Id=43
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ketika seorang instruktur dihapus dari batch {term_classroom_module_1}","th":""}}' WHERE Email_Type_Id=44
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ketika tanggal jatuh tempo untuk {term_selfpaced_module_1} telah diubah","th":""}}' WHERE Email_Type_Id=45
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ketika {term_selfpaced_module_1} diset ulang untuk {term_learner_1}","th":""}}' WHERE Email_Type_Id=46
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ketika {term_learner_1} tidak dihapus dari {term_selfpaced_module_1}","th":""}}' WHERE Email_Type_Id=47
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_selfpaced_module_1} - Pengingat penyelesaian","th":""}}' WHERE Email_Type_Id=48
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Ketika sebuah sertifikat telah diterbitkan untuk {grad_skill_short_1} buku nilai","th":""}}' WHERE Email_Type_Id=49
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Sesi Langsung diakhiri, dengan wawasan tentang aktivitas Kolaborasi","th":""}}' WHERE Email_Type_Id=50
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Modul {term_mooc_module_1} telah dipublikasikan ke {term_learner_ *}","th":""}}' WHERE Email_Type_Id=51
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"{term_journey_1} telah ditugaskan ke {term_learner_n}","th":""}}' WHERE Email_Type_Id=52
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Peserta, moderator, atau presenter dihapus dari {term_live_module_1}","th":""}}' WHERE Email_Type_Id=53
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Beri tahu {term_learner_1} ketika batch ILT ditandai sebagai dibatalkan","th":""}}' WHERE Email_Type_Id=54
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Beri tahu pelatih ketika batch ILT dibatalkan","th":""}}' WHERE Email_Type_Id=55
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Akun pengguna yang aman telah dibuat untuk mereka","th":""}}' WHERE Email_Type_Id=56
UPDATE Constants_Email_Types SET Locale_Settings = N'{"Email_Type_Description":{"bh-ind":"Email rekomendasi hasil personalisasi yang terdiri dari {term_module_n} berdasarkan riwayat {term_learner_1}.","th":""}}' WHERE Email_Type_Id=57

GO


-- New column in  Locale_Settings in Constants_Email_Types
IF COL_LENGTH('Constants_Role_Permissions', 'Locale_Settings') IS  NULL
BEGIN
	ALTER TABLE dbo.Constants_Role_Permissions ADD Locale_Settings nvarchar(MAX) NULL
END	
GO

-- Updating Locale_Settings in Constants_Role_Permissions, with Indonesian test data
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Tambahkan {term_skill_short_1}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=1
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Tambahkan {term_selfpaced_module_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=2
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Pelajari {term_skill_short_1}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=3
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Daftarkan diri sendiri ke {term_skill_short_1}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=4
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Mengelola semua Pengaturan","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=5
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Jadwalkan {term_live_module_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=13
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Kirim {term_live_module_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=14
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Sedang {term_live_module_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=15
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Tambahkan {term_mooc_module_n}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=16
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Lihat {term_skill_short_1} Analytics","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=17
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Tambahkan {term_program_1}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=18
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Kirim {term_live_module_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=19
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Kelola pengguna di bawah {term_skill_short_1}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=20
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Posting ke {term_buzz_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=21
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Posting ke {term_buzz_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=22
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Membalas posting di {term_buzz_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=23
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Membalas posting di {term_buzz_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=24
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Tambahkan {term_classroom_module_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=25
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Kirim {term_classroom_module_*}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=26
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Lihat {term_selfpaced_module_n}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=27
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Lihat {term_mooc_module_n}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=28
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Lihat {term_live_module_n}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=29
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Lihat {term_classroom_module_n}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=30
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Publikasikan {term_selfpaced_module_n}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=31
UPDATE Constants_Role_Permissions SET Locale_Settings = N'{"User_Role_Permission_Name":{"bh-ind":"Tambahkan Batch di bawah {term_classroom_module_n}","th":""}}' WHERE User_Role_Permission_Segment = 'Corporate' AND User_Role_Permission_Id=32

GO


-- Create new table for Constants_Leaderboard_Point_Definitions
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE='BASE TABLE' 
				AND TABLE_NAME='Constants_Leaderboard_Point_Definitions')
BEGIN
	PRINT 'Creating new table Constants_Leaderboard_Point_Definitions'
	CREATE TABLE [dbo].[Constants_Leaderboard_Point_Definitions](
		[Event_Id] [int] IDENTITY(1,1) NOT NULL,
		[Event_Name] [nvarchar](100) NOT NULL,
		[Description] [nvarchar](500) NOT NULL,
		[Category] [nvarchar](100) NOT NULL,
		[Locale_Settings] [nvarchar](max) NULL,
	 CONSTRAINT [PK_Constants_Leaderboard_Point_Definitions_1] PRIMARY KEY CLUSTERED 
	(
		[Event_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
END
GO

-- Populate table Constants_Leaderboard_Point_Definitions from app settings
IF (SELECT COUNT(*) FROM Constants_Leaderboard_Point_Definitions) = 0
BEGIN
	-- INsert into Constants_Leaderboard_Point_Definitions
	PRINT 'Inserting pointsTableDefinitions into Constants_Leaderboard_Point_Definitions';
	DECLARE @PointDefs NVARCHAR(MAX) = (SELECT Setting_Value from Application_Settings WHERE Setting_Id = 18);
	INSERT INTO Constants_Leaderboard_Point_Definitions (Event_Name, Description, Category)
	SELECT * FROM 
	OPENJSON(@PointDefs, '$.pointsTableDefinitions')
	WITH (
		eventName NVARCHAR(100),
		description NVARCHAR(500),
		category NVARCHAR(100)
	)

	-- BELOW CODE COMMENTED OUT AS WE DONT WANT TO REMOVE THIS JSON, for mobile app
	-- Delete pointsTableDefinitions prop from Application setting 18
	--PRINT 'Removing pointsTableDefinitions from application setting';
	--UPDATE Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTableDefinitions', NULL)
	--WHERE Setting_Id = 18;
END
GO

-- populate default texts for existing english using Google translate
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Every user login","th":"ไทย - Every user login"},"Category":{"bh-ind":"Gabung","th":"เข้าสู่ระบบ"}}' WHERE Event_Id=1
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a {term_selfpaced_module_1} by a {term_learner_1}","th":"ไทย - Completion of a {term_selfpaced_module_1} by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=2
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Bonus points for a {term_learner_1} when he/she completes a {term_selfpaced_module_1} before its due date","th":"ไทย - Bonus points for a {term_learner_1} when he/she completes a {term_selfpaced_module_1} before its due date"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=3
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Bonus points for a {term_learner_1} when he/she scores maximum points in an Assessment","th":"ไทย - Bonus points for a {term_learner_1} when he/she scores maximum points in an Assessment"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=4
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Points awarded to {term_learner_n} for attending a {term_classroom_module_1}","th":"ไทย - Points awarded to {term_learner_n} for attending a {term_classroom_module_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=5
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a {term_mooc_module_1} by a {term_learner_1}","th":"ไทย - Completion of a {term_mooc_module_1} by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=6
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Points awarded to {term_learner_n} for attending a {term_live_module_1}","th":"ไทย - Points awarded to {term_learner_n} for attending a {term_live_module_1}"},"Category":{"bh-ind":"{term_live_module_1}","th":"{term_live_module_1}"}}' WHERE Event_Id=7
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Points awarded to {term_learner_n} for watching the replay of a {term_live_module_1}","th":"ไทย - Points awarded to {term_learner_n} for watching the replay of a {term_live_module_1}"},"Category":{"bh-ind":"{term_live_module_1}","th":"{term_live_module_1}"}}' WHERE Event_Id=8
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Points awarded to {term_learner_n} for attending a {term_live_module_1} and watching its replay","th":"ไทย - Points awarded to {term_learner_n} for attending a {term_live_module_1} and watching its replay"},"Category":{"bh-ind":"{term_live_module_1}","th":"{term_live_module_1}"}}' WHERE Event_Id=9
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - The percentage of session duration of a {term_live_module_1}, based on which attendance points should be awarded to {term_learner_n}","th":"ไทย - The percentage of session duration of a {term_live_module_1}, based on which attendance points should be awarded to {term_learner_n}"},"Category":{"bh-ind":"{term_live_module_1}","th":"{term_live_module_1}"}}' WHERE Event_Id=10
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - The percentage of replay duration of a {term_live_module_1}, based on which points should be awarded to {term_learner_n} for watching the replay","th":"ไทย - The percentage of replay duration of a {term_live_module_1}, based on which points should be awarded to {term_learner_n} for watching the replay"},"Category":{"bh-ind":"{term_live_module_1}","th":"{term_live_module_1}"}}' WHERE Event_Id=11
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Every {term_buzz_1} post creation","th":"ไทย - Every {term_buzz_1} post creation"},"Category":{"bh-ind":"{term_buzz_1}","th":"{term_buzz_1}"}}' WHERE Event_Id=12
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a Document activty (within a {term_module_1}) by a {term_learner_1}","th":"ไทย - Completion of a Document activty (within a {term_module_1}) by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=13
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Submission of a subjective-type Assessment (within a {term_module_1}) by a {term_learner_1}","th":"ไทย - Submission of a subjective-type Assessment (within a {term_module_1}) by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=14
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Points to a {term_learner_1} for passing an objective-type Assessment (within a {term_module_1})","th":"ไทย - Points to a {term_learner_1} for passing an objective-type Assessment (within a {term_module_1})"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=15
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Points to a {term_learner_1} for failing an objective-type Assessment (within a {term_module_1})","th":"ไทย - Points to a {term_learner_1} for failing an objective-type Assessment (within a {term_module_1})"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=16
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a Weblink activty (within a {term_module_1}) by a {term_learner_1}","th":"ไทย - Completion of a Weblink activty (within a {term_module_1}) by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=17
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a Video (within a {term_module_1}) by a {term_learner_1}","th":"ไทย - Completion of a Video (within a {term_module_1}) by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=18
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a SCORM/HTML package (within a {term_module_1}) by a {term_learner_1}","th":"ไทย - Completion of a SCORM/HTML package (within a {term_module_1}) by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=19
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a YouTube video (within a {term_module_1}) by a {term_learner_1}","th":"ไทย - Completion of a YouTube video (within a {term_module_1}) by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=20
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a Flashcard activty (within a {term_module_1}) by a {term_learner_1}","th":"ไทย - Completion of a Flashcard activty (within a {term_module_1}) by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=21
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Only on a user''s first login","th":"ไทย - Only on a user''s first login"},"Category":{"bh-ind":"Gabung","th":"เข้าสู่ระบบ"}}' WHERE Event_Id=22
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Submission of a survey associated with a {term_selfpaced_module_1} by a {term_learner_1}","th":"ไทย - Submission of a survey associated with a {term_selfpaced_module_1} by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=23
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Submission of a survey associated with a {term_classroom_module_1} by a {term_learner_1}","th":"ไทย - Submission of a survey associated with a {term_classroom_module_1} by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=24
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Points awarded to {term_learner_n} for attending an External {term_classroom_module_1}","th":"ไทย - Points awarded to {term_learner_n} for attending an External {term_classroom_module_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=25
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of an article {term_artefact_1} by a {term_learner_1}","th":"ไทย - Completion of an article {term_artefact_1} by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=26
UPDATE Constants_Leaderboard_Point_Definitions SET Locale_Settings = N'{"Description":{"bh-ind":"BH - Completion of a video {term_artefact_1} by a {term_learner_1}","th":"ไทย - Completion of a video {term_artefact_1} by a {term_learner_1}"},"Category":{"bh-ind":"Belajar","th":"การเรียนรู้"}}' WHERE Event_Id=27

GO


IF OBJECT_ID ('Users_Status_Log', 'U') IS NULL
BEGIN
   CREATE TABLE Users_Status_Log 
   (
		Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
		User_Id INT NOT NULL,
		Old_User_Status INT NOT NULL,
		New_User_Status INT NOT NULL,
		Changed_On DATETIME,
		Updated_On DATETIME
	);
END

GO


Update Constants_Email_Types set Email_Subject = 'You have been invited for a {{moduleTerminology}} : {{liveModuleName}}' where Email_Type_Id = 3
GO

Update Constants_Email_Types set Email_Subject = 'A {{moduleTerminology}} : {{liveModuleName}} has just started' where Email_Type_Id = 4
GO

Update Constants_Email_Types set Email_Subject = '{{moduleTerminology}} : {{liveModuleName}} has been updated', Email_Placeholders = Email_Placeholders + ',moduleTerminology,liveModuleName' where Email_Type_Id IN (37,38,39)
GO

Update Constants_Email_Types set Email_Subject = '{{moduleTerminology}} : {{liveModuleName}} has been cancelled', Email_Placeholders = Email_Placeholders + ',moduleTerminology,liveModuleName' where Email_Type_Id IN (40,41,42)
GO

Update Constants_Email_Types set Email_Subject = 'You have been removed from the {{moduleTerminology}} : {{liveModuleName}}', Email_Placeholders = Email_Placeholders + ',moduleTerminology' where Email_Type_Id = 53
GO


CREATE OR ALTER  PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS    
    
BEGIN    
    
BEGIN TRY    
 BEGIN TRANSACTION    
  DECLARE @adminUserId INT    
  DECLARE @tblUserIds TABLE (UserId INT)    
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')    
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))    
    
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)    
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)    
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)    
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)    
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)    
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'    
    
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)    
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)    
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)    
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)    
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)    
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)    
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)    
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'    
    
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)    
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'    
    
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)    
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'    
    
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)  
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'  
  
    
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
    IF @isK12 = 1    
    BEGIN    
      -- check if user has created courses and transfer ownership    
      UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      -- check if user has created batches and transfer ownership    
      UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      EXEC InsertToDeletedTable 'Batches_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Course_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Learner_Class_Participation',@whereConditionForParticipant_Id;    
      DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Student_Parent_Mapping',@whereConditionForStudent_Parent_Mapping;    
      DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'GradeBook_Custom_Component_Student_Scores',@whereConditionForStudent_User_Id;    
      DELETE FROM GradeBook_Custom_Component_Student_Scores  WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds);    
    END    
    ELSE    
    BEGIN    
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;    
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);     
    
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;    
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	  
	  EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;    
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 
    
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;    
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
  
      EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;    
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
    
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;  
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);  
  
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;    
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourney_Id;    
      DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForJourney_Id;    
      DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForJourney_Id;    
      DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Learner_Journeys',@whereConditionForCreated_By;    
      DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;    
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;    
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;   
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);    
    END    
    
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)    
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)    
    
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;    
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;    
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;    
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Document_Activity_Details',@whereConditionForCreated_By;    
    DELETE FROM Document_Activity_Details WHERE Created_By IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;    
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;    
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;    
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;    
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;    
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;    
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;    
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Meta_Data',@whereConditionForUser_Id;    
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;    
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;    
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;    
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;    
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;    
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));    
    
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;    
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;    
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;    
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;    
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;    
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));    
    
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;    
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);     
    
	EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id; 
	DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;    
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;    
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;    
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;    
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;    
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  

 COMMIT TRANSACTION    
END TRY    
BEGIN CATCH    
 IF(@@TRANCOUNT > 0)    
  ROLLBACK TRANSACTION;    
 THROW    
END CATCH    
    
END    


GO



/****** Object:  StoredProcedure [dbo].[GetDefaultSkillMappingDetails]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetDefaultSkillMappingDetails]
GO
/****** Object:  StoredProcedure [dbo].[GetDefaultSkillMappingDetails]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

------


CREATE PROCEDURE [dbo].[GetDefaultSkillMappingDetails]
	@skillId INT = null
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblMappingIds') IS NOT NULL
--    DROP TABLE #tblMappingIds

--IF OBJECT_ID('tempdb..#tblFieldIds') IS NOT NULL
--    DROP TABLE #tblFieldIds

--IF OBJECT_ID('tempdb..#tblEligibleUserIdsForMappingIds') IS NOT NULL
--    DROP TABLE #tblEligibleUserIdsForMappingIds


CREATE TABLE #tblMappingIds (Id INT identity(1,1),Mapping_Id INT NOT NULL)  
CREATE TABLE #tblFieldIds (Id INT identity(1,1),Field_Id INT NOT NULL)  
CREATE TABLE #tblEligibleUserIdsForMappingIds (Mapping_Id INT,User_Id INT)  
DECLARE @query NVARCHAR(MAX) = ''  
DECLARE @fieldIdCount INT  
DECLARE @mappingIdCount INT  
DECLARE @fieldLoopCounter INT = 1  
DECLARE @mappingLoopCounter INT = 1  
DECLARE @fieldId INT  
DECLARE @userCount INT  
DECLARE @mappingId INT  
  
INSERT INTO #tblMappingIds select Mapping_Id from User_Defined_Fields_Skills_Mapping   
SET @mappingIdCount = (SELECT COUNT(Id) from #tblMappingIds)  
  
WHILE(@mappingLoopCounter <= @mappingIdCount)  
BEGIN   
  SET @mappingId = (SELECT Mapping_Id from #tblMappingIds WHERE Id = @mappingLoopCounter)  
  INSERT INTO #tblFieldIds select distinct Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingId  
  SET @fieldIdCount = (SELECT COUNT(Id) from #tblFieldIds)  
  SET @query = ''  
  WHILE(@fieldLoopCounter <= @fieldIdCount)  
  BEGIN  
   SET @fieldId = (SELECT Field_Id from #tblFieldIds WHERE Id = @fieldLoopCounter)  
   IF @query != ''  
   BEGIN  
    SET @query = @query + ' INTERSECT '  
   END  
   SET @query = @query + 'select distinct User_Meta_Data.User_Id from User_Meta_Data 
   inner join Users on User_Meta_Data.User_Id = Users.User_Id 
   where Users.User_Status <> 2 and Field_Id = ' + cast(@fieldId as varchar(20)) + ' and Field_Value in (' +   
    STUFF((SELECT ',''' + cast(List_Item_Id as varchar(20)) + ''''  
     FROM UDFS_Mapping_Field_Value_Associations  
     WHERE Field_Id = @fieldId and Mapping_Id = @mappingId  
     FOR XML PATH('')  
     ), 1, 1, '')  
     + ') '  
   SET @fieldLoopCounter = @fieldLoopCounter + 1        
  END  
  
  IF @query != ''  
  BEGIN  
   SET @query = '
       INSERT INTO #tblEligibleUserIdsForMappingIds select @mappingId,User_Id from  
      (' + @query  
      + ')a   
      '  
  END  
  --INSERT INTO #tblEligibleUserIdsForMappingIds EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
   EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
  
SET @mappingLoopCounter = @mappingLoopCounter + 1  
END  


  
select   
Mapping_Id as mappingId,  
(  
  select count(distinct User_Id)  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id = udfSkillsMapping.Mapping_Id  
) as userCount,  
(  
  select   
  Target_Competency_Level as competencyLevel,  
  Is_Mandatory as isMandatory,  
  Skills.Skill_Id as skillId,  
  skill_Name as name,  
  skill_Description as description,  
  Skill_Image_Url as imageUrl,  
  Programs.Program_Id as programId,  
  Program_Name as programName,  
  Program_Description as programDescription,  
  (  
  select count(distinct User_Id) from Skill_Users_Mapping where Skill_Id = Skills.Skill_Id and User_Context_Id  = 2  
  and User_Id in   
  (  
  select User_Id  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id   
  )  
  ) as userCount  
  from UDFS_Mapping_Skill_Associations  
  inner join Skills on UDFS_Mapping_Skill_Associations.Skill_Id = Skills.Skill_Id  
  inner join Programs on Skills.Program_Id = Programs.Program_Id  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id 
  FOR JSON PATH   
) as defaultSkillsJson,  
(  
  select   
  Field_Id as fieldId,  
  Field_Name as fieldName,  
  Field_Type as fieldType,  
  null as fieldValue,  
  null as fieldCondition,  
  Is_Mandatory as isMandatory,  
  JSON_QUERY('[' +    
   STUFF((SELECT ',' + cast(List_Item_Id as varchar(20))  
   FROM UDFS_Mapping_Field_Value_Associations  
   WHERE Mapping_Id = udfSkillsMapping.Mapping_Id   
   FOR XML PATH('')  
   ), 1, 1, '')  
  + ']') as [values],  
  (  
  select   
  List_Item_Id as listItemId,  
  List_Item_Value as listItemValue,  
  List_Item_Condition as listItemCondition,  
  cast(0 as bit) as isAssignedToUsers  
  from User_Defined_Fields_List_Master where Field_Id = orgMetaDataDefinitions.Field_Id  
  FOR JSON PATH   
  ) as allowedValues  
  from Organisation_Meta_Data_Definitions orgMetaDataDefinitions  
  where Field_Id in (select Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id = udfSkillsMapping.Mapping_Id )  
  ORDER BY Field_Name  
  FOR JSON PATH ,INCLUDE_NULL_VALUES      
) as qualifyingFieldsJson  
from User_Defined_Fields_Skills_Mapping udfSkillsMapping  
where 
(
	(
		@skillId is null 
		or  
		Mapping_Id in
		(
			select Mapping_Id from UDFS_Mapping_Skill_Associations where Skill_Id = @skillId
		)
	)
)

END

GO



SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		Arun J
-- Create date: 27th April 2020
-- Description:	Returns all the upcoming live and classroom modules for a given user id
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetUpcomingModuleIdsForUser] 
	-- Add the parameters for the stored procedure here
	@userId int
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	select m.Module_ID 
	from Modules m
	where 
	m.Allow_Self_Enrollment = 1
	and m.Module_Author != @userId
	and NOT EXISTS (
		select 1 from
		Module_Audiences
		where m.Module_ID = Module_ID 
		and User_Id = @userId
	)
	and (
		(
			m.Module_Type = 4 --classroom
			and m.Module_State in (2, 4)
			and exists (
				select 1 from
				Module_Batches mb
				where mb.Module_Id = m.Module_ID
				and mb.Batch_Status in (2, 4) --exclude completed
				and mb.Batch_Status != 1 --exclude draft
				and ISJSON(ISNULL(mb.Batch_MetaData, '')) = 1
				and (
					(
						CAST(JSON_VALUE(mb.Batch_MetaData,'$.isNominationBatch') AS BIT) = 1
						and mb.Batch_Start_Date > GETUTCDATE()
					)
					or
					(
						CAST(JSON_VALUE(mb.Batch_MetaData,'$.isNominationBatch') AS BIT) = 0
						and JSON_VALUE(mb.Batch_MetaData, '$.registrationClosingDate') > GETUTCDATE()
					)
				)

			)
		)
		or
		(
			m.Module_Type = 2 -- live module
			and m.Module_Metadata is not null
			and ISJSON(m.Module_Metadata) = 1
			and ISDATE(JSON_VALUE(m.Module_Metadata, '$.scheduledDate')) = 1
			and JSON_VALUE(m.Module_Metadata, '$.scheduledDate') > GETUTCDATE()
		)
	) 
 
END
GO





/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Modules_View]
GO
/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[Modules_View] AS      

SELECT
  P.Program_Id,    
  P.Program_name,    
  M.Skill_Id,    
  S.Skill_Name,    
  M.Module_Id,    
  M.Module_Name,    
  Module_Description,    
  MT.Type_Name Module_Type,  
  M.Search_Keywords,
  M.Search_Priority,
  CASE
  when M.Module_Type=3  THEN     
	   (SELECT  Partner_Name FROM MOOC_PARTNERS     
	   WHERE Partner_Id in (SELECT Partner_Id from MOOC_Course_Catalog    
	   where MOOC_Course_ID = M.Module_LessonId))      
  WHEN M.Module_Type=1 and ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' THEN     
   isnull((Select Partner_Name from MOOC_Partners where Partner_Id = JSON_VALUE(M.Module_Metadata,'$.moduleCourseType')), isnull(MT.pluralForm, MT.type_name))
  ELSE isnull(MT.pluralForm, MT.type_name)
  END AS Partner_Name,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		U.UDF_Associations
	END
  ELSE
	U.UDF_Associations
  END AS UDF_Associations,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		MF.UDF_Fields_With_Restriction
	END
  ELSE MF.UDF_Fields_With_Restriction
  END AS UDF_Fields_With_Restriction,
  MTAG.Module_Tags,
  MTAG.Primary_Module_Tags,
  MTAG.Secondary_Module_Tags,
  CASE
  --A Module is searchable provided
  --1. It is a published classroom module and Allow_Self_Enrollment is True and the classroom is self enrollable
  --	For a classroom to be self enrollable there should be a batch record in Module_Batches which
  --	should either be a nomination batch with future registrationClosingDate and having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or for normal batch both batchEndDate and registrationClosingDate should be future date
  --	and either enrollment type is "always waitlist" having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or if enrollment type is "enroll if capacity available" having infinite capacity or capacity > confirmed participant count
  --2. It is either a Live Module or published non-classroom Module having Allow_Self_Enrollment set to true
  WHEN M.Module_Type = 4 and M.Module_State in (2,4) and M.Allow_Self_Enrollment = 1 and 
	EXISTS (
		Select distinct moduleId from (
			Select Module_Id as moduleId,
			Batch_Id as batchId,
			Batch_MetaData as batchMeta,
			CASE
			WHEN JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') IS NOT NULL AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') != ''
			THEN
			JSON_VALUE(Batch_MetaData,'$.registrationClosingDate')
			ELSE NULL END as registrationClosingDate,
			JSON_VALUE(Batch_MetaData,'$.allowedEnrollmentType') as allowedEnrollmentType,
			CAST(JSON_VALUE(Batch_MetaData,'$.allowWaitList') AS BIT) as allowWaitList,
			JSON_VALUE(Batch_MetaData,'$.capacity') AS capacity,
			JSON_VALUE(Batch_MetaData,'$.waitlistCapacity') AS waitlistCapacity,
			CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') AS BIT) AS isNominationBatch,
			Batch_End_Date as batchEndDate,
			ISNULL(waitlistedUsersCount, 0) waitlistedUsersCount,
			ISNULL(confirmedUsersCount, 0) confirmedUsersCount
			from Module_Batches 
			left join (
				Select Batch_Id as Classroom_Batch_Id, 
					SUM(
						CASE 
						WHEN Batch_user_status = 2 THEN 1
						ELSE 0
						END
					) as waitlistedUsersCount,
					SUM(
						CASE 
						WHEN Batch_user_status = 1 THEN 1
						ELSE 0
						END 
					) as confirmedUsersCount
				From Classroom_Module_Users
				Where Batch_user_status in (1, 2)
				Group By Batch_Id
			) as b on b.Classroom_Batch_Id = Batch_Id
			where Module_Id = M.Module_ID
			AND Batch_Status != 3
			AND Batch_MetaData IS NOT NULL 
			AND LEN(Batch_MetaData) > 0 
			AND ISJSON(Batch_MetaData) > 0
		  ) as module_batches
		  where 
		  (
				-- Nomination Batches--
			  (
				 isNominationBatch = 1
				 AND
				 ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				 AND
				 (ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
			  )
			  OR
			  -- Normal Batches --
			  (
				  ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  ISNULL(batchEndDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  (
					 (
						  allowedEnrollmentType = 0
						  AND
						  (
							allowWaitList = 1
							AND 
							(
								(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
								OR
								(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
							)
						  )	
						  OR
						  (
							allowWaitList = 0
							AND 
							(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
						  )
					)
					OR
					(
							allowedEnrollmentType = 1
							AND
							(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
					)
				)
			)
		)
	) THEN
	1
  WHEN ( M.Module_Type = 2 or (M.Module_State in (2,4) AND M.Module_Type != 4)) and M.Allow_Self_Enrollment = 1 THEN
	1
  ELSE 0
  END AS Is_Learner_Searchable,
  CASE 
  WHEN M.Module_Type = 2 AND 
	   (M.Module_Metadata IS NOT NULL AND LEN(M.Module_Metadata) > 0) AND ISJSON(M.Module_Metadata) > 0  AND ISNULL(JSON_VALUE(M.Module_Metadata,'$.scheduledDate'), '') != ''
  THEN 1
  ELSE 
	CASE 
	WHEN M.Module_State in (2,4) THEN 
	1
	ELSE 0
	END
  END 	AS Is_Trainer_Searchable,		
  (
	select concat('[', string_agg(module_dates, ','), ']') from (
		select distinct  
			CASE
			WHEN Batch_Start_date is null and Batch_End_Date is not null THEN
				concat('"',FORMAT(Batch_End_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is not null and Batch_End_Date is null THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is null and Batch_End_Date is null THEN
				null
			WHEN FORMAT(Batch_Start_date, 'yyyyMM') = FORMAT(Batch_End_date, 'yyyyMM') THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			ELSE
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM') ,'"')
			END as Module_Dates,
			Module_Id
		from module_batches
		where module_id = M.module_id
	) MD group by module_id
  ) Module_Dates,
  M.Updated_On,
  M.Strictly_Enforce_Discoverability_Targets,
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  isnull(ma.Self_Enrollment_Count, 0) Self_Enrollment_Count,
  ma.Enrolled_User_Ids
FROM Modules M
inner join Skills S on S.Skill_ID = m.Skill_Id
inner join Programs p on S.Program_Id = P.Program_Id
left join (
	select module_id,
	concat('[', string_agg(CONCAT('"',field_id,':', list_item_id,'"'), ','), ']') UDF_Associations
	from Module_User_Defined_Field_Associations
	group by module_id
) U on M.Module_ID = U.Module_Id 
LEFT JOIN (
	select module_id, concat('[', string_agg(concat('"',field_id,'"'), ','), ']') UDF_Fields_With_Restriction from 
	(
		select distinct field_id, module_id from Module_User_Defined_Field_Associations
	) Module_Field_With_Restriction
	group by module_id
) MF on M.Module_Id = MF.Module_id
LEFT JOIN (
	select	module_id, 
			concat('[', string_agg(CONCAT('"', MT.Tag_Id,'"'), ','), ']') Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, CONCAT('"', MT.Tag_Name,'"'), null), ','), ']') Primary_Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, null, CONCAT('"', MT.Tag_Name,'"')), ','), ']') Secondary_Module_Tags
	from Module_Tag_Mapping MTM
	join Module_Tags MT on MT.Tag_Id = MTM.Tag_id
	group by module_id
) MTAG on M.Module_Id = MTAG.Module_Id
LEFT JOIN (
	select modules.Module_Id, 
		max(batch_end_date) Batch_End_Date, 
		count(*) batch_count,
		count(batch_end_date) batch_end_date_count
	from module_batches, modules 
	where module_batches.module_id = modules.module_id
	and module_type = 4
	group by modules.Module_Id
) B on M.Module_Id = B.Module_Id
inner join (
	select en_terminology.*, MT.* from (
		select Type_Id, Type_Name,
		CASE
			WHEN TYPE_ID = 1 THEN
				'term_selfpaced_module'
			WHEN TYPE_ID = 2 THEN
				'term_live_module'
			WHEN TYPE_ID = 3 THEN
				'term_mooc_module'
			WHEN TYPE_ID = 4 THEN
				'term_classroom_module'
			END as item_identifier
		from constants_module_types ) MT
	left join (
		select en_terminology.* from Organization_Information O
		cross apply
		openjson(O.terminology_information) as terminologies
		cross apply 
		openjson(terminologies.[value]) 
		with (
			itemIdentifier nvarchar(200),
			itemName nvarchar(200),
			pluralForm nvarchar(200)
		) as en_terminology
		where [key] = 'en'
	) as en_terminology on MT.item_identifier = en_terminology.itemIdentifier
) MT on M.Module_Type = Mt.Type_Id
left join (
	select sum(
			 case 
			 when Enrollment_Type = 2 then
				1
			 else 0 end
			) Self_Enrollment_Count, 
		   Module_Id,
		   -- casting has to be done if not then 
		   -- EntityFramework takes the maximum length of column values
		   -- instead of taking varchar(MAX)
		   concat('[', string_agg(concat('"', cast(User_Id as nvarchar(max)), '"'), ','), ']') Enrolled_User_Ids
	from Module_Audiences
	group by Module_ID
) ma on m.Module_ID = ma.Module_ID

GO



CREATE OR ALTER  PROCEDURE [dbo].[TriggerSkillMappingForUsers]    
 @mappingID INT    
AS    
    
BEGIN    
    
--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL    
--    DROP TABLE #tblUserIds    
    
--IF OBJECT_ID('tempdb..#tblSkillIds') IS NOT NULL    
--    DROP TABLE #tblSkillIds    
    
--IF OBJECT_ID('tempdb..#tblUserIdsNotInSkillMapping') IS NOT NULL    
--    DROP TABLE #tblUserIdsNotInSkillMapping    
    
CREATE TABLE #tblUserIds    
(    
 Id INT IDENTITY(1,1),    
 User_Id INT NOT NULL    
)    
    
CREATE TABLE #tblSkillIds    
(    
 Id INT IDENTITY(1,1),    
 Skill_Id INT NOT NULL    
)    
    
CREATE TABLE #tblUserIdsNotInSkillMapping    
(    
 User_Id INT NOT NULL    
)    
  
CREATE TABLE #tblSkillUsersNewlyMapped    
(    
 Skill_Id INT NOT NULL,  
 User_Id INT NOT NULL  
)    
    
DECLARE @SkillAssignmentCount INT = 0     
DECLARE @assignCompulsoryModule BIT    
    
BEGIN TRY    
 BEGIN TRANSACTION    
    
  DECLARE @fieldIdCount INT    
  DECLARE @userIdCount INT    
  DECLARE @skillIdCount INT    
  DECLARE @userLoopCounter INT = 1    
  DECLARE @skillLoopCounter INT = 1    
  DECLARE @userId INT    
  DECLARE @skillId INT    
    
    
  DECLARE @userContext INT    
  DECLARE @userRoleName NVARCHAR(20)    
  SET @userContext = 2    
  SET @userRoleName = (SELECT DISTINCT TOP 1 User_Role_Name FROM User_Roles WHERE User_Role_Context_Id = 2)    
    
    
  SET @fieldIdCount = (SELECT count(DISTINCT Field_Id) from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingID)    
    
  INSERT INTO #tblUserIds     
  SELECT User_Meta_Data.User_Id from User_Meta_Data INNER JOIN UDFS_Mapping_Field_Value_Associations    
  ON User_Meta_Data.Field_Id = UDFS_Mapping_Field_Value_Associations.Field_Id AND User_Meta_Data.Field_Value = CAST (UDFS_Mapping_Field_Value_Associations.List_Item_Id AS NVARCHAR(20))  
  INNER JOIN Users on User_Meta_Data.User_Id = Users.User_Id
   WHERE Mapping_Id=@mappingID AND ISNUMERIC(TRY_PARSE(Field_Value AS INT)) = 1 AND User_Status <> 2
   GROUP BY User_Meta_Data.User_Id HAVING count(DISTINCT UDFS_Mapping_Field_Value_Associations.field_Id) = @fieldIdCount    
    
  INSERT INTO #tblSkillIds select DISTINCT Skill_Id from UDFS_Mapping_Skill_Associations where Mapping_Id = @mappingID     
    
  SET @userIdCount = (select count(User_Id) from #tblUserIds)    
  SET @skillIdCount = (select count(Skill_Id) from #tblSkillIds)    
    
  IF @userIdCount > 0 AND @skillIdCount > 0 AND ISNULL(@userRoleName,'') != ''    
  BEGIN    
   WHILE(@skillLoopCounter <= @skillIdCount)      
   BEGIN      
    SET @skillId =  (SELECT Skill_Id FROM #tblSkillIds WHERE ID = @skillLoopCounter)     
    INSERT INTO #tblUserIdsNotInSkillMapping SELECT User_Id FROM #tblUserIds WHERE User_Id NOT IN     
    (    
     SELECT User_Id FROM Skill_Users_Mapping WHERE Skill_ID = @skillId and Skill_User_Role_Name = @userRoleName   
    )    
    
    INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level)       
    SELECT @skillId,User_Id,@userContext,0,GETUTCDATE(),@userRoleName,0 FROM #tblUserIdsNotInSkillMapping    
    
    SET @SkillAssignmentCount = @SkillAssignmentCount + (SELECT COUNT(1) FROM #tblUserIdsNotInSkillMapping)    
  
 -- Keep adding the newly mapped users into each skill into #tblSkillUsersNewlyMapped  
 INSERT INTO #tblSkillUsersNewlyMapped (Skill_ID,User_Id)   
    SELECT @skillId,User_Id FROM #tblUserIdsNotInSkillMapping    
    
    truncate table #tblUserIdsNotInSkillMapping    
    SET @skillLoopCounter = @skillLoopCounter + 1            
   END      
    
    SET @assignCompulsoryModule = 1    
  END     
 COMMIT TRANSACTION    
END TRY    
BEGIN CATCH    
 IF(@@TRANCOUNT > 0)    
  ROLLBACK TRANSACTION;    
 THROW    
END CATCH    
    
    
SELECT @SkillAssignmentCount    
SELECT @assignCompulsoryModule    
SELECT Skill_Id FROM #tblSkillIds    
SELECT User_Id FROM #tblUserIds    
SELECT Skill_Id, User_Id FROM #tblSkillUsersNewlyMapped  
    
    
END    
  
GO



SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER  PROCEDURE [dbo].[UpdateParticipantQuestionResponses]
		@participantQuizResponses NVARCHAR(MAX),
		@userId int,
		@quizId int
AS

BEGIN

CREATE TABLE #participantAnswers
(
QuizId INT,
ParticipantUserId int,
QuestionNo int,
ParticipantAnswerData NVARCHAR(MAX),
IsCorrect bit
)

insert into #participantAnswers
(QuizId,ParticipantUserId,QuestionNo,ParticipantAnswerData,IsCorrect)
SELECT 
@quizId,
@userId,
CAST(QuestionNo AS INT),
ParticipantAnswerData,
case when LOWER(IsCorrect) = 'true' then 1 ELSE 0 END
FROM OPENJSON (@participantQuizResponses)
WITH 
(
    [QuestionNo] NVARCHAR(20)  '$.questionNo',
    [ParticipantAnswerData] NVARCHAR(MAX) '$.participantAnswerData' AS JSON, 
    [IsCorrect] NVARCHAR(20) '$.isCorrect'
)


MERGE Quiz_Participant_Answers  USING #participantAnswers ppa
ON Quiz_Participant_Answers.Quiz_Id = @quizId AND Quiz_Participant_Answers.Participant_User_Id = ppa.ParticipantUserId AND Quiz_Participant_Answers.Question_No = ppa.QuestionNo
WHEN MATCHED THEN
UPDATE SET Quiz_Participant_Answers.Participant_Answer_Data = ppa.ParticipantAnswerData,Quiz_Participant_Answers.Is_Correct = ppa.IsCorrect,Quiz_Participant_Answers.Updated_On = GETUTCDATE()
WHEN NOT MATCHED THEN
INSERT (Quiz_Id,Participant_User_Id,Question_No,Participant_Answer_Data,Is_Correct,Updated_On,Participant_Answer) 
VALUES (ppa.QuizId,ppa.ParticipantUserId,ppa.QuestionNo,ppa.ParticipantAnswerData,ppa.IsCorrect,GETUTCDATE(),0);
END


GO



CREATE OR ALTER TRIGGER [TrgAfterUpdate_Users] ON [dbo].[Users]
FOR UPDATE  
AS  

INSERT INTO Users_Status_Log
(
User_Id,
Old_User_Status,
New_User_Status,
Changed_On,
Updated_On
)
select
inserted.User_Id,
deleted.User_Status,
inserted.User_Status,
GETUTCDATE(),
GETUTCDATE()
from inserted
INNER JOIN deleted on inserted.User_Id = deleted.User_Id
where inserted.User_Status <> deleted.User_Status


GO

ALTER TABLE [dbo].[Users] ENABLE TRIGGER [TrgAfterUpdate_Users]
GO


