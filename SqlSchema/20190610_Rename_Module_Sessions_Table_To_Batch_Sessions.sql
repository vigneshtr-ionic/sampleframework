Delete Module_Sessions

Delete Module_Sessions_DELETED

exec sp_rename 'Module_sessions','Batch_Sessions'

exec sp_rename 'Module_sessions_DELETED','Batch_Sessions_DELETED'