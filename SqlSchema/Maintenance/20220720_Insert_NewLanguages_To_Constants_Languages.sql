IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'bg' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('bg', N'Bulgarian (български)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'el' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('el', N'Greek (Ελληνικά)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'hu' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('hu', N'Hungarian (Magyar)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'lt' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('lt', N'Lithuanian (lietuvių)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'pl' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('pl', N'Polish (Polski)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'ro' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('ro', N'Romanian (Română)')
END

GO