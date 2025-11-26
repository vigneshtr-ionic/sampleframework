CREATE TABLE IF NOT EXISTS public.e_signatures (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            action_name VARCHAR(150) NOT NULL,
            description VARCHAR(500),
            message TEXT NOT NULL,
            configuration JSONB NOT NULL,
            created_by INT NOT NULL REFERENCES users(user_id),
            created_on TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
            updated_on TIMESTAMP,
			Tenant_id character varying(100) COLLATE pg_catalog."default"
        );

CREATE TABLE IF NOT EXISTS public.e_signature_entity_mappings (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            signature_id UUID NOT NULL REFERENCES public.e_signatures(id),  
            entity_id INT NOT NULL,     
            entity_type INT NOT NULL,
            created_by INT NOT NULL REFERENCES public.users(user_id),               
            created_on TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
			Tenant_id character varying(100) COLLATE pg_catalog."default"
        );


CREATE TABLE IF NOT EXISTS public.e_signature_audit_logs (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            signature_id UUID NOT NULL REFERENCES public.e_signatures(id), 
            e_signature_mapping_id UUID NOT NULL REFERENCES public.e_signature_entity_mappings(id),
            learner_id INT NOT NULL REFERENCES public.users(user_id),
            learner_timestamp TIMESTAMP,
            created_on TIMESTAMP  DEFAULT (current_timestamp AT TIME ZONE 'UTC'),
            updated_on TIMESTAMP,
			Tenant_id character varying(100) COLLATE pg_catalog."default"
        );









