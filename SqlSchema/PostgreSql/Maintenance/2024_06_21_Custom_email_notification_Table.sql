CREATE TABLE IF NOT EXISTS Custom_Email_Notification (
    Id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    Module_Id INT NOT NULL UNIQUE,
    Created_On TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
    Recipient JSONB,
    Subject VARCHAR(650),
    Body TEXT,
    Trigger_Frequency JSONB,
    Language VARCHAR(10),
    Is_Enabled BOOLEAN,
    Updated_On TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
    Created_By INT,
    Meta_data JSONB,
	Tenant_id character varying(100) COLLATE pg_catalog."default"

);
