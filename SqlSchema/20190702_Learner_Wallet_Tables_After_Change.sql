/****** Object:  Table [dbo].[Wallet_Budget_Breakup]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_Budget_Breakup](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_Type] [int] NOT NULL,
	[Provider_Type] [int] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Allotted_Total_Budget] [decimal](18, 2) NOT NULL,
	[Cost_Per_Module] [decimal](18, 2) NOT NULL,
	[Completion_Reward] [decimal](18, 2) NOT NULL,
	[Created_On] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Updated_Session_Id] [nvarchar](100) NOT NULL,
 CONSTRAINT [PK_Wallet_Budget_Breakup] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Wallet_Budget_Breakup_DELETED]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_Budget_Breakup_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_Type] [int] NOT NULL,
	[Provider_Type] [int] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Allotted_Total_Budget] [decimal](18, 2) NOT NULL,
	[Cost_Per_Module] [decimal](18, 2) NOT NULL,
	[Completion_Reward] [decimal](18, 2) NOT NULL,
	[Created_On] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Updated_Session_Id] [nvarchar](100) NOT NULL,
 CONSTRAINT [PK_Wallet_Budget_Breakup_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Wallet_Budget_Breakup_History]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_Budget_Breakup_History](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Version_Number] [int] NOT NULL,
	[Module_Type] [int] NOT NULL,
	[Provider_Type] [int] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Allotted_Total_Budget] [decimal](18, 2) NOT NULL,
	[Cost_Per_Module] [decimal](18, 2) NOT NULL,
	[Completion_Reward] [decimal](18, 2) NOT NULL,
	[Created_On] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Updated_Session_Id] [nvarchar](100) NOT NULL,
 CONSTRAINT [PK_Wallet_Budget_Breakup_History] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Wallet_Budget_Breakup_History_DELETED]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Version_Number] [int] NOT NULL,
	[Module_Type] [int] NOT NULL,
	[Provider_Type] [int] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Allotted_Total_Budget] [decimal](18, 2) NOT NULL,
	[Cost_Per_Module] [decimal](18, 2) NOT NULL,
	[Completion_Reward] [decimal](18, 2) NOT NULL,
	[Created_On] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Updated_Session_Id] [nvarchar](100) NOT NULL,
 CONSTRAINT [PK_Wallet_Budget_Breakup_History_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Wallet_Transactions]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_Transactions](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Transaction_Type] [smallint] NOT NULL,
	[Wallet_Addition] [decimal](18, 2) NOT NULL,
	[Wallet_Withdrawl] [decimal](18, 2) NOT NULL,
	[Transaction_Date] [datetime] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Wallet_Transactions] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Wallet_Transactions_DELETED]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_Transactions_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Transaction_Type] [smallint] NOT NULL,
	[Wallet_Addition] [decimal](18, 2) NOT NULL,
	[Wallet_Withdrawl] [decimal](18, 2) NOT NULL,
	[Transaction_Date] [datetime] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Wallet_Transactions_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Wallet_User_Allocations]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_User_Allocations](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Amount_Opening_Balance] [decimal](18, 2) NOT NULL,
	[Allocated_On] [datetime] NOT NULL,
	[Amount_Current_Balance] [decimal](18, 2) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Wallet_User_Allocations] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Wallet_User_Allocations_DELETED]    Script Date: 03-07-2019 13:04:07 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Wallet_User_Allocations_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Amount_Opening_Balance] [decimal](18, 2) NOT NULL,
	[Allocated_On] [datetime] NOT NULL,
	[Amount_Current_Balance] [decimal](18, 2) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Wallet_User_Allocations_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Module_Type]  DEFAULT ((0)) FOR [Module_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Provider_Type]  DEFAULT ((0)) FOR [Provider_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Module_Id]  DEFAULT ((0)) FOR [Module_Id]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Allotted_Total_Budget]  DEFAULT ((0)) FOR [Allotted_Total_Budget]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Cost_Per_Module]  DEFAULT ((0)) FOR [Cost_Per_Module]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Completion_Reward]  DEFAULT ((0)) FOR [Completion_Reward]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Created_On]  DEFAULT (getutcdate()) FOR [Created_On]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Module_Type]  DEFAULT ((0)) FOR [Module_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Provider_Type]  DEFAULT ((0)) FOR [Provider_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Module_Id]  DEFAULT ((0)) FOR [Module_Id]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Allotted_Total_Budget]  DEFAULT ((0)) FOR [Allotted_Total_Budget]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Cost_Per_Module]  DEFAULT ((0)) FOR [Cost_Per_Module]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Completion_Reward]  DEFAULT ((0)) FOR [Completion_Reward]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Created_On]  DEFAULT (getutcdate()) FOR [Created_On]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Version_Number]  DEFAULT ((0)) FOR [Version_Number]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Module_Type]  DEFAULT ((0)) FOR [Module_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Provider_Type]  DEFAULT ((0)) FOR [Provider_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Module_Id]  DEFAULT ((0)) FOR [Module_Id]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Allotted_Total_Budget]  DEFAULT ((0)) FOR [Allotted_Total_Budget]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Cost_Per_Module]  DEFAULT ((0)) FOR [Cost_Per_Module]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Completion_Reward]  DEFAULT ((0)) FOR [Completion_Reward]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Created_On]  DEFAULT (getutcdate()) FOR [Created_On]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Version_Number]  DEFAULT ((0)) FOR [Version_Number]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Module_Type]  DEFAULT ((0)) FOR [Module_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Provider_Type]  DEFAULT ((0)) FOR [Provider_Type]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Module_Id]  DEFAULT ((0)) FOR [Module_Id]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Allotted_Total_Budget]  DEFAULT ((0)) FOR [Allotted_Total_Budget]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Cost_Per_Module]  DEFAULT ((0)) FOR [Cost_Per_Module]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Completion_Reward]  DEFAULT ((0)) FOR [Completion_Reward]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Created_On]  DEFAULT (getutcdate()) FOR [Created_On]
GO
ALTER TABLE [dbo].[Wallet_Budget_Breakup_History_DELETED] ADD  CONSTRAINT [DF_Wallet_Budget_Breakup_History_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_Transactions] ADD  CONSTRAINT [DF_Wallet_Transactions_User_Id]  DEFAULT ((0)) FOR [User_Id]
GO
ALTER TABLE [dbo].[Wallet_Transactions] ADD  CONSTRAINT [DF_Wallet_Transactions_Transaction_Type]  DEFAULT ((0)) FOR [Transaction_Type]
GO
ALTER TABLE [dbo].[Wallet_Transactions] ADD  CONSTRAINT [DF_Wallet_Transactions_Wallet_Addition]  DEFAULT ((0)) FOR [Wallet_Addition]
GO
ALTER TABLE [dbo].[Wallet_Transactions] ADD  CONSTRAINT [DF_Wallet_Transactions_Wallet_Withdrawl]  DEFAULT ((0)) FOR [Wallet_Withdrawl]
GO
ALTER TABLE [dbo].[Wallet_Transactions] ADD  CONSTRAINT [DF_Wallet_Transactions_Transaction_Date]  DEFAULT (getutcdate()) FOR [Transaction_Date]
GO
ALTER TABLE [dbo].[Wallet_Transactions] ADD  CONSTRAINT [DF_Wallet_Transactions_Module_Id]  DEFAULT ((0)) FOR [Module_Id]
GO
ALTER TABLE [dbo].[Wallet_Transactions] ADD  CONSTRAINT [DF_Wallet_Transactions_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_Transactions_DELETED] ADD  CONSTRAINT [DF_Wallet_Transactions_DELETED_User_Id]  DEFAULT ((0)) FOR [User_Id]
GO
ALTER TABLE [dbo].[Wallet_Transactions_DELETED] ADD  CONSTRAINT [DF_Wallet_Transactions_DELETED_Transaction_Type]  DEFAULT ((0)) FOR [Transaction_Type]
GO
ALTER TABLE [dbo].[Wallet_Transactions_DELETED] ADD  CONSTRAINT [DF_Wallet_Transactions_DELETED_Wallet_Addition]  DEFAULT ((0)) FOR [Wallet_Addition]
GO
ALTER TABLE [dbo].[Wallet_Transactions_DELETED] ADD  CONSTRAINT [DF_Wallet_Transactions_DELETED_Wallet_Withdrawl]  DEFAULT ((0)) FOR [Wallet_Withdrawl]
GO
ALTER TABLE [dbo].[Wallet_Transactions_DELETED] ADD  CONSTRAINT [DF_Wallet_Transactions_DELETED_Transaction_Date]  DEFAULT (getutcdate()) FOR [Transaction_Date]
GO
ALTER TABLE [dbo].[Wallet_Transactions_DELETED] ADD  CONSTRAINT [DF_Wallet_Transactions_DELETED_Module_Id]  DEFAULT ((0)) FOR [Module_Id]
GO
ALTER TABLE [dbo].[Wallet_Transactions_DELETED] ADD  CONSTRAINT [DF_Wallet_Transactions_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations] ADD  CONSTRAINT [DF_Wallet_User_Allocations_User_Id]  DEFAULT ((0)) FOR [User_Id]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations] ADD  CONSTRAINT [DF_Wallet_User_Allocations_Amount_Opening_Balance]  DEFAULT ((0)) FOR [Amount_Opening_Balance]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations] ADD  CONSTRAINT [DF_Wallet_User_Allocations_Allocated_On]  DEFAULT (getutcdate()) FOR [Allocated_On]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations] ADD  CONSTRAINT [DF_Wallet_User_Allocations_Amount_Current_Balance]  DEFAULT ((0)) FOR [Amount_Current_Balance]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations] ADD  CONSTRAINT [DF_Wallet_User_Allocations_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations_DELETED] ADD  CONSTRAINT [DF_Wallet_User_Allocations_DELETED_User_Id]  DEFAULT ((0)) FOR [User_Id]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations_DELETED] ADD  CONSTRAINT [DF_Wallet_User_Allocations_DELETED_Amount_Opening_Balance]  DEFAULT ((0)) FOR [Amount_Opening_Balance]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations_DELETED] ADD  CONSTRAINT [DF_Wallet_User_Allocations_DELETED_Allocated_On]  DEFAULT (getutcdate()) FOR [Allocated_On]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations_DELETED] ADD  CONSTRAINT [DF_Wallet_User_Allocations_DELETED_Amount_Current_Balance]  DEFAULT ((0)) FOR [Amount_Current_Balance]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations_DELETED] ADD  CONSTRAINT [DF_Wallet_User_Allocations_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO
ALTER TABLE [dbo].[Wallet_Transactions]  WITH CHECK ADD  CONSTRAINT [FK_Wallet_Transactions_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Wallet_Transactions] CHECK CONSTRAINT [FK_Wallet_Transactions_Users]
GO
ALTER TABLE [dbo].[Wallet_User_Allocations]  WITH CHECK ADD  CONSTRAINT [FK_Wallet_User_Allocations_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Wallet_User_Allocations] CHECK CONSTRAINT [FK_Wallet_User_Allocations_Users]
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'0 for free floating cash' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup', @level2type=N'COLUMN',@level2name=N'Module_Type'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Same as Partner_ID from MOOC_Partners. 0 for free floating cash. ' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup', @level2type=N'COLUMN',@level2name=N'Provider_Type'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Default is 0; Non-zero for specific module-level override. ' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup', @level2type=N'COLUMN',@level2name=N'Module_Id'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Can be 0, when Module_ID is non-zero' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup', @level2type=N'COLUMN',@level2name=N'Allotted_Total_Budget'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Start from 1 for each module_id (including 0)' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup_History', @level2type=N'COLUMN',@level2name=N'Version_Number'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'0 for free floating cash' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup_History', @level2type=N'COLUMN',@level2name=N'Module_Type'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Same as Partner_ID from MOOC_Partners. 0 for free floating cash. ' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup_History', @level2type=N'COLUMN',@level2name=N'Provider_Type'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Default is 0; Non-zero for specific module-level override. ' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup_History', @level2type=N'COLUMN',@level2name=N'Module_Id'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Can be 0, when Module_ID is non-zero' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Budget_Breakup_History', @level2type=N'COLUMN',@level2name=N'Allotted_Total_Budget'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'1 - Opening Allocation, 2 - Course Consumption, 3 - Credit back, 4 - Recharges' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Transactions', @level2type=N'COLUMN',@level2name=N'Transaction_Type'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'For Types 1, 3 and 4' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Transactions', @level2type=N'COLUMN',@level2name=N'Wallet_Addition'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'For Type 2' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_Transactions', @level2type=N'COLUMN',@level2name=N'Wallet_Withdrawl'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Initial allocated amount' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_User_Allocations', @level2type=N'COLUMN',@level2name=N'Amount_Opening_Balance'
GO
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'This is constantly updated and shows current balance. Should equal Sum(Wallet_Addition) - Sum(Wallet_Withdrawl) in the transaction table at any point of time. ' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Wallet_User_Allocations', @level2type=N'COLUMN',@level2name=N'Amount_Current_Balance'
GO
