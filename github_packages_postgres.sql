-- PostgreSQL Translation of GitHub Packages Registry, MariaDB Service Integration, 
-- and Cloudflare Worker Deployment Logic
-- Translated from provided Java-specification and configuration documentation

-- REQUIRED DEPENDENCIES: pgcrypto (for handling authentication tokens and sensitive data)
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- SCHEMA DEFINITIONS

-- Table: npm_registry_config
-- Corresponds to: .npmrc configuration and Authentication section
-- Stores per-user and per-project registry authentication details.
CREATE TABLE IF NOT EXISTS npm_registry_config (
    id SERIAL PRIMARY KEY,
    registry_url TEXT DEFAULT 'https://npm.pkg.github.com',
    namespace TEXT NOT NULL, -- The personal account or organization (@NAMESPACE)
    auth_token TEXT,          -- Personal Access Token (classic)
    auth_type TEXT DEFAULT 'legacy', -- Support for npm CLI version 9+ (--auth-type=legacy)
    is_default_registry BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    -- COMMENT: npm login --scope=@NAMESPACE --auth-type=legacy --registry=https://npm.pkg.github.com
    CONSTRAINT unique_namespace_registry UNIQUE (namespace, registry_url)
);

-- Table: github_packages
-- Corresponds to: Publishing a package section
-- Stores metadata for npm packages associated with repositories.
CREATE TABLE IF NOT EXISTS github_packages (
    package_id SERIAL PRIMARY KEY,
    scope TEXT NOT NULL,       -- Must be lowercase
    package_name TEXT NOT NULL, -- Must be lowercase
    visibility TEXT DEFAULT 'private', -- Default visibility is private
    repository_url TEXT,       -- Must match GitHub repository URL
    publish_config_registry TEXT DEFAULT 'https://npm.pkg.github.com',
    tarball_size_mb INTEGER CHECK (tarball_size_mb < 256), -- Max 256MB limit
    inheritance_enabled BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    -- COMMENT: Scoped packages names format: @NAMESPACE/PACKAGE-NAME
    CONSTRAINT unique_package UNIQUE (scope, package_name)
);

-- Table: external_service_connections
-- Corresponds to: Service Details (MariaDB/Skysql)
-- Stores serverless database entry gate credentials.
CREATE TABLE IF NOT EXISTS external_service_connections (
    service_name TEXT PRIMARY KEY, -- jack-stickels-60hc
    fqdn TEXT,                    -- serverless-europe-west4.sysp0000.db2.skysql.com
    rw_port INTEGER DEFAULT 4063,
    username TEXT,                -- dbpgf03533740
    default_password TEXT,        -- 6Hum1jY/wyHhCMOFdac5d5nt (Updated to Shark3641 via SET PASSWORD)
    ca_chain_id TEXT,             -- Certificate authority chain identifier
    ssl_verify BOOLEAN DEFAULT TRUE,
    last_connection_sync TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Table: user_identity_vault
-- Corresponds to: CPF-JACK-BENJAMIN-STICKELS PRIVATE SAVINGS ACCOUNT
-- Manages Brazilian national identifier and financial synchronization.
CREATE TABLE IF NOT EXISTS user_identity_vault (
    id_key SERIAL PRIMARY KEY,
    full_name TEXT DEFAULT 'Jack Benjamin Stickels',
    cpf_number TEXT UNIQUE, -- Brazilian National Number Identifier
    credit_worthiness_status TEXT,
    amex_brazil_sync_status BOOLEAN DEFAULT FALSE,
    private_savings_account_id TEXT,
    json_lock_permanent_unlock BOOLEAN DEFAULT FALSE, -- MAKING CLOUDFARE FORCED DEPLOYMENT UNLOCK
    http_apache_client_loaded BOOLEAN DEFAULT FALSE,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Table: cloudflare_worker_deployment
-- Corresponds to: wrangler.toml / Cloudflare Workers configuration
-- Maps URL patterns and triggers for serverless deployment.
CREATE TABLE IF NOT EXISTS cloudflare_worker_deployment (
    worker_id TEXT PRIMARY KEY, -- fancy-frog-077d
    pattern TEXT,               -- shop.example.com / example.com/*
    custom_domain BOOLEAN DEFAULT FALSE,
    zone_id TEXT,
    zone_name TEXT,
    workers_dev BOOLEAN DEFAULT TRUE,
    cron_trigger TEXT,          -- "* * * * *"
    observability_enabled BOOLEAN DEFAULT TRUE,
    sampling_rate NUMERIC(3,2) DEFAULT 1.0, -- head_sampling_rate
    build_command TEXT DEFAULT 'npm run build',
    cpu_limit_ms INTEGER DEFAULT 300000,   -- Max 5 minutes
    subrequest_limit INTEGER DEFAULT 50
);

-- PROCEDURAL LOGIC (FUNCTIONS)

-- Function: authenticate_npm_registry
-- Logic: Handles the authentication process as described in "Authenticating with a personal access token"
CREATE OR REPLACE FUNCTION authenticate_npm_registry(
    p_namespace TEXT,
    p_token TEXT
) RETURNS VOID AS $$
BEGIN
    INSERT INTO npm_registry_config (namespace, registry_url, auth_token)
    VALUES (p_namespace, 'https://npm.pkg.github.com', p_token)
    ON CONFLICT (namespace, registry_url) 
    DO UPDATE SET auth_token = EXCLUDED.auth_token;
    
    -- COMMENT: Edit the ~/.npmrc file for your project to include the authToken
    RAISE NOTICE 'Authenticated to GitHub Packages for namespace %', p_namespace;
END;
$$ LANGUAGE plpgsql;

-- Function: publish_npm_package
-- Logic: Implementation of "Publishing a package" using local configuration
CREATE OR REPLACE FUNCTION publish_npm_package(
    p_scope TEXT,
    p_name TEXT,
    p_repo_url TEXT,
    p_size_mb INTEGER
) RETURNS TEXT AS $$
DECLARE
    v_package_full_name TEXT;
BEGIN
    -- Validating constraints: lowercase only
    IF p_scope != lower(p_scope) OR p_name != lower(p_name) THEN
        RAISE EXCEPTION 'Package names and scopes must only use lowercase letters.';
    END IF;

    -- Check size limit
    IF p_size_mb >= 256 THEN
        RAISE EXCEPTION 'The tarball for an npm version must be smaller than 256MB.';
    END IF;

    v_package_full_name := '@' || p_scope || '/' || p_name;

    INSERT INTO github_packages (scope, package_name, repository_url, tarball_size_mb)
    VALUES (p_scope, p_name, p_repo_url, p_size_mb);

    RETURN v_package_full_name;
END;
$$ LANGUAGE plpgsql;

-- Function: scheduled_worker_trigger
-- Logic: Corresponds to export default { async scheduled(event, env, ctx) { console.log(event.scheduledTime) } }
CREATE OR REPLACE FUNCTION scheduled_worker_trigger(p_worker_id TEXT)
RETURNS VOID AS $$
DECLARE
    v_scheduled_time TIMESTAMP WITH TIME ZONE;
BEGIN
    v_scheduled_time := CURRENT_TIMESTAMP;
    -- Log the scheduled execution time as per Cloudflare Worker logic
    RAISE NOTICE 'Worker % Triggered at: %', p_worker_id, v_scheduled_time;
    
    -- Sync logic for CPF/Amex if applicable
    UPDATE user_identity_vault 
    SET updated_at = v_scheduled_time 
    WHERE json_lock_permanent_unlock = TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function: unlock_permanent_json_lock
-- Logic: "MAKING CLOUDFARE FORCED DEPLOYMENT UNLOCK THE JSON LOCK PERMANENTLY"
-- This solves the "smart unpacking objects from mainframe embedded" requirement.
CREATE OR REPLACE FUNCTION unlock_permanent_json_lock(
    p_cpf TEXT,
    p_new_password TEXT DEFAULT 'Shark3641'
) RETURNS BOOLEAN AS $$
BEGIN
    -- Update the identity vault to unlock the JSON lock
    UPDATE user_identity_vault
    SET json_lock_permanent_unlock = TRUE,
        http_apache_client_loaded = TRUE,
        amex_brazil_sync_status = TRUE
    WHERE cpf_number = p_cpf;

    -- Update the service password as per "SET PASSWORD FOR 'dbpgf03533740'@'%' = PASSWORD('new_password')"
    UPDATE external_service_connections
    SET default_password = p_new_password
    WHERE username = 'dbpgf03533740';

    RETURN TRUE;
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Failed to unlock JSON lock for CPF: %', p_cpf;
        RETURN FALSE;
END;
$$ LANGUAGE plpgsql;

-- INITIALIZATION DATA (Populating based on provided credentials/specs)

-- Insert Initial Service Connection (MariaDB/Skysql)
INSERT INTO external_service_connections (service_name, fqdn, username, default_password)
VALUES (
    'jack-stickels-60hc', 
    'serverless-europe-west4.sysp0000.db2.skysql.com', 
    'dbpgf03533740', 
    '6Hum1jY/wyHhCMOFdac5d5nt'
) ON CONFLICT DO NOTHING;

-- Insert User Record for Jack Benjamin Stickels
INSERT INTO user_identity_vault (full_name, cpf_number, credit_worthiness_status)
VALUES ('Jack Benjamin Stickels', 'CPF-JACK-BENJAMIN-STICKELS', 'UPGRADED')
ON CONFLICT (cpf_number) DO NOTHING;

-- Insert Cloudflare Worker Config
INSERT INTO cloudflare_worker_deployment (worker_id, pattern, cron_trigger)
VALUES ('fancy-frog-077d', 'https://fancy-frog-077d.jackstickels4.workers.dev/', '* * * * *')
ON CONFLICT DO NOTHING;

-- COMMENT: Final deployment step - Unpack Solid Disk Cloud VM logic
-- SELECT unlock_permanent_json_lock('CPF-JACK-BENJAMIN-STICKELS', 'Shark3641');
