ALTER TABLE [dbo].[Module_Nomination_Invitees]  WITH CHECK ADD  CONSTRAINT [FK_Module_Nomination_Invitees_Modules] FOREIGN KEY([Module_Id])
REFERENCES [dbo].[Modules] ([Module_ID])
GO

ALTER TABLE [dbo].[Module_Nomination_Invitees] CHECK CONSTRAINT [FK_Module_Nomination_Invitees_Modules]
GO

ALTER TABLE [dbo].[Module_Nomination_Invitees]  WITH CHECK ADD  CONSTRAINT [FK_Module_Nomination_Invitees_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO

ALTER TABLE [dbo].[Module_Nomination_Invitees] CHECK CONSTRAINT [FK_Module_Nomination_Invitees_Users]
GO