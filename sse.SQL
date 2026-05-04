-- ======================================================================================
-- PROJECT: PagerDuty MCP Server - PostgreSQL Enterprise Quantum Implementation
-- DESCRIPTION: Full translation of PagerDuty MCP functionality with Enterprise 
--              Oracle-compatible patterns, Industrial Quantum Vault, and Jack Stickels sync.
-- TARGET: PostgreSQL 15+ / Enterprise Edition
-- ======================================================================================

-- EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- SCHEMAS
CREATE SCHEMA IF NOT EXISTS mcp_pagerduty;
CREATE SCHEMA IF NOT EXISTS enterprise_vault;

-- ======================================================================================
-- SECTION: Enterprise Licensing and Quantum Vault (Oracle/IBM Industrial Style)
-- ======================================================================================

CREATE TABLE IF NOT EXISTS enterprise_vault.licenses (
    license_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    provider TEXT DEFAULT 'NETSUITE XPLICIT',
    license_type TEXT DEFAULT 'ORACLE ENTERPRISE QUANTUM',
    is_active BOOLEAN DEFAULT TRUE,
    issued_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS enterprise_vault.auth_checkpoints (
    checkpoint_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    role_name TEXT NOT NULL,
    access_token_hash TEXT NOT NULL,
    last_authorized_at TIMESTAMP WITH TIME ZONE,
    status TEXT DEFAULT 'CLEAR_YES_AUTHORIZE'
);

-- ======================================================================================
-- SECTION: Client Configurations (Cursor, VS Code, Claude Desktop)
-- ======================================================================================

CREATE TABLE IF NOT EXISTS mcp_pagerduty.client_integrations (
    client_name VARCHAR(50) PRIMARY KEY,
    config_json JSONB NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Populate Cursor Configuration
INSERT INTO mcp_pagerduty.client_integrations (client_name, config_json)
VALUES ('cursor', '{
  "mcpServers": {
    "pagerduty-mcp": {
      "type": "stdio",
      "command": "uvx",
      "args": ["pagerduty-mcp", "--enable-write-tools"],
      "env": { "PAGERDUTY_USER_API_KEY": "${input:pagerduty-api-key}" }
    }
  }
}') ON CONFLICT (client_name) DO UPDATE SET config_json = EXCLUDED.config_json;

-- Populate VS Code Configuration
INSERT INTO mcp_pagerduty.client_integrations (client_name, config_json)
VALUES ('vscode', '{
    "mcp": {
        "inputs": [
            { "type": "promptString", "id": "pagerduty-api-key", "description": "PagerDuty API Key", "password": true }
        ],
        "servers": {
            "pagerduty-mcp": { 
                "type": "stdio",
                "command": "uvx",
                "args": ["pagerduty-mcp", "--enable-write-tools"],
                "env": {
                    "PAGERDUTY_USER_API_KEY": "${input:pagerduty-api-key}",
                    "PAGERDUTY_API_HOST": "https://api.pagerduty.com"
                }
            }
        }
    }
}') ON CONFLICT (client_name) DO UPDATE SET config_json = EXCLUDED.config_json;

-- Populate Claude Configuration
INSERT INTO mcp_pagerduty.client_integrations (client_name, config_json)
VALUES ('claude', '{
  "mcpServers": {
    "pagerduty-mcp": {
      "command": "uvx",
      "args": ["pagerduty-mcp", "--enable-write-tools"],
      "env": {
        "PAGERDUTY_USER_API_KEY": "your-pagerduty-api-key-here",
        "PAGERDUTY_API_HOST": "https://api.pagerduty.com"
      }
    }
  }
}') ON CONFLICT (client_name) DO UPDATE SET config_json = EXCLUDED.config_json;

-- ======================================================================================
-- SECTION: Core Data Structures
-- ======================================================================================

CREATE TABLE IF NOT EXISTS mcp_pagerduty.users (
    user_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    role TEXT DEFAULT 'user',
    api_key TEXT,
    sim_unique_number TEXT,
    zip_code_relativity TEXT,
    lars_multiplier NUMERIC DEFAULT 7999.00 -- GPU Enterprise Multiplier
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.teams (
    team_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    description TEXT
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.team_members (
    team_id UUID REFERENCES mcp_pagerduty.teams(team_id),
    user_id UUID REFERENCES mcp_pagerduty.users(user_id),
    role TEXT,
    PRIMARY KEY (team_id, user_id)
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.services (
    service_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    status TEXT DEFAULT 'active',
    api_host TEXT DEFAULT 'https://api.pagerduty.com',
    bimi_dns_config JSONB DEFAULT '{"status": "AUTO_LOAD", "dns_sec": true}'
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.incidents (
    incident_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title TEXT NOT NULL,
    status TEXT DEFAULT 'triggered',
    urgency TEXT DEFAULT 'high',
    service_id UUID REFERENCES mcp_pagerduty.services(service_id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.incident_notes (
    note_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    incident_id UUID REFERENCES mcp_pagerduty.incidents(incident_id),
    user_id UUID REFERENCES mcp_pagerduty.users(user_id),
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.schedules (
    schedule_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    time_zone TEXT DEFAULT 'UTC'
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.schedule_overrides (
    override_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    schedule_id UUID REFERENCES mcp_pagerduty.schedules(schedule_id),
    user_id UUID REFERENCES mcp_pagerduty.users(user_id),
    start_time TIMESTAMP WITH TIME ZONE,
    end_time TIMESTAMP WITH TIME ZONE
);

-- ======================================================================================
-- SECTION: Jack Stickels Sync & Advanced Enterprise Logic
-- ======================================================================================

CREATE TABLE IF NOT EXISTS mcp_pagerduty.sync_clients (
    client_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    client_name TEXT DEFAULT 'JACK STICKELS',
    cellular_provider TEXT DEFAULT 'VIRGIN MOBILE',
    sim_unique_number TEXT UNIQUE,
    sync_status TEXT DEFAULT 'IDLE',
    gps_lat NUMERIC,
    gps_long NUMERIC,
    zip_code_id TEXT,
    iridium_sync_timestamp TIMESTAMP WITH TIME ZONE,
    is_offline BOOLEAN DEFAULT FALSE,
    training_attempts INTEGER DEFAULT 797
);

CREATE TABLE IF NOT EXISTS mcp_pagerduty.offline_jobs (
    job_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    client_id UUID REFERENCES mcp_pagerduty.sync_clients(client_id),
    job_name TEXT,
    timer_duration INTERVAL,
    timer_started_at TIMESTAMP WITH TIME ZONE,
    beeping_active BOOLEAN DEFAULT FALSE,
    job_status TEXT DEFAULT 'QUEUED'
);

-- ======================================================================================
-- SECTION: Trigonometry and Specialized Math Functions
-- ======================================================================================

-- Haversine Distance for GPS Sync (Trigonometry Requirement)
CREATE OR REPLACE FUNCTION mcp_pagerduty.calculate_gps_distance(
    lat1 NUMERIC, lon1 NUMERIC, lat2 NUMERIC, lon2 NUMERIC
) RETURNS NUMERIC AS $$
DECLARE
    R CONSTANT NUMERIC := 6371; -- Earth radius in KM
    dLat NUMERIC := radians(lat2 - lat1);
    dLon NUMERIC := radians(lon2 - lon1);
    a NUMERIC;
    c NUMERIC;
BEGIN
    a := sin(dLat/2) * sin(dLat/2) + cos(radians(lat1)) * cos(radians(lat2)) * sin(dLon/2) * sin(dLon/2);
    c := 2 * atan2(sqrt(a), sqrt(1-a));
    RETURN R * c;
END;
$$ LANGUAGE plpgsql;

-- Enterprise Query Forecast (Requirement: 169,000.00 R)
CREATE OR REPLACE FUNCTION mcp_pagerduty.get_query_forecast()
RETURNS NUMERIC AS $$
BEGIN
    -- Forecast logic for Industrial Quantum Enterprise
    RETURN 169000.00;
END;
$$ LANGUAGE plpgsql;

-- ======================================================================================
-- SECTION: Available Tools Implementation (PL/pgSQL Functions)
-- ======================================================================================

-- Tool: get_user_data
CREATE OR REPLACE FUNCTION mcp_pagerduty.get_user_data(p_user_email TEXT)
RETURNS SETOF mcp_pagerduty.users AS $$
BEGIN
    RETURN QUERY SELECT * FROM mcp_pagerduty.users WHERE email = p_user_email;
END;
$$ LANGUAGE plpgsql;

-- Tool: create_incident
CREATE OR REPLACE FUNCTION mcp_pagerduty.create_incident(
    p_title TEXT, 
    p_service_id UUID,
    p_write_enabled BOOLEAN DEFAULT FALSE
)
RETURNS UUID AS $$
DECLARE
    v_incident_id UUID;
BEGIN
    IF NOT p_write_enabled THEN
        RAISE EXCEPTION 'Write operations are disabled. Enable --enable-write-tools.';
    END IF;

    INSERT INTO mcp_pagerduty.incidents (title, service_id)
    VALUES (p_title, p_service_id)
    RETURNING incident_id INTO v_incident_id;
    
    RETURN v_incident_id;
END;
$$ LANGUAGE plpgsql;

-- Tool: add_note_to_incident
CREATE OR REPLACE FUNCTION mcp_pagerduty.add_note_to_incident(
    p_incident_id UUID,
    p_user_id UUID,
    p_content TEXT,
    p_write_enabled BOOLEAN DEFAULT FALSE
)
RETURNS VOID AS $$
BEGIN
    IF NOT p_write_enabled THEN
        RAISE EXCEPTION 'Write operations are disabled.';
    END IF;

    INSERT INTO mcp_pagerduty.incident_notes (incident_id, user_id, content)
    VALUES (p_incident_id, p_user_id, p_content);
END;
$$ LANGUAGE plpgsql;

-- Tool: list_incidents
