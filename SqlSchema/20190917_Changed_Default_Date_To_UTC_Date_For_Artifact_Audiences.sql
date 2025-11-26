ALTER TABLE Artifact_Audiences DROP CONSTRAINT [DF_Artifact_Audiences_Enrolled_On];
ALTER TABLE Artifact_Audiences ADD CONSTRAINT [DF_Artifact_Audiences_Enrolled_On]  DEFAULT (getutcdate()) FOR [Enrolled_On];

ALTER TABLE Artifact_Audiences DROP CONSTRAINT [DF_Artifact_Audiences_Updated_On] ;
ALTER TABLE Artifact_Audiences ADD CONSTRAINT [DF_Artifact_Audiences_Updated_On]   DEFAULT (getutcdate()) FOR [Updated_On];
