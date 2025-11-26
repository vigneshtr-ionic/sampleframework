ALTER TABLE [Learner_Artifact_Analytics] DROP CONSTRAINT [DF_Learner_Artifact_Analytics_Viewed_On];
ALTER TABLE [Learner_Artifact_Analytics] ADD CONSTRAINT [DF_Learner_Artifact_Analytics_Viewed_On]  DEFAULT (getutcdate()) FOR [Viewed_On];

ALTER TABLE [Learner_Artifact_Analytics] DROP CONSTRAINT [DF_Learner_Artifact_Analytics_Updated_On] ;
ALTER TABLE [Learner_Artifact_Analytics] ADD CONSTRAINT [DF_Learner_Artifact_Analytics_Updated_On]   DEFAULT (getutcdate()) FOR [Updated_On];
