-- =====================================================================================
-- SECTION: Hugging Face MCP Marketplace Integration
-- Extended girlfriend portal with Hugging Face MCP marketplace capabilities
-- =====================================================================================

-- 1) ALTER girlfriend_portal_access to add Hugging Face marketplace fields
ALTER TABLE girlfriend_portal_access
ADD COLUMN IF NOT EXISTS huggingface_marketplace_url VARCHAR(500) DEFAULT 'https://huggingface.co/models',
ADD COLUMN IF NOT EXISTS huggingface_mcp_enabled BOOLEAN DEFAULT TRUE,
ADD COLUMN IF NOT EXISTS discovery_enabled BOOLEAN DEFAULT TRUE,
ADD COLUMN IF NOT EXISTS marketplace_profile_id VARCHAR(255),
ADD COLUMN IF NOT EXISTS job_discovery_webhook VARCHAR(500),
ADD COLUMN IF NOT EXISTS last_marketplace_sync TIMESTAMP;

-- 2) Create table for Hugging Face MCP marketplace jobs
CREATE TABLE IF NOT EXISTS huggingface_mcp_jobs (
    job_id SERIAL PRIMARY KEY,
    portal_id INTEGER REFERENCES girlfriend_portal_access(portal_id),
    job_title VARCHAR(255) NOT NULL,
    job_description TEXT,
    mcp_server_name VARCHAR(255),
    mcp_endpoint_url VARCHAR(500),
    marketplace_url VARCHAR(500),
    required_skills VARCHAR(500),
    compensation DECIMAL(15, 2),
    currency VARCHAR(10) DEFAULT 'USD',
    job_status VARCHAR(50) DEFAULT 'ACTIVE',
    posted_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expiration_date TIMESTAMP,
    discovery_rank INTEGER DEFAULT 1,
    is_featured BOOLEAN DEFAULT FALSE
);

-- 3) Create table for marketplace job applications
CREATE TABLE IF NOT EXISTS huggingface_marketplace_applications (
    app_id SERIAL PRIMARY KEY,
    job_id INTEGER REFERENCES huggingface_mcp_jobs(job_id),
    portal_id INTEGER REFERENCES girlfriend_portal_access(portal_id),
    applicant_name VARCHAR(255),
    applicant_email VARCHAR(255),
    application_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    application_status VARCHAR(50) DEFAULT 'PENDING',
    notes TEXT
);

-- 4) Create view for girlfriend marketplace discovery
CREATE OR REPLACE VIEW v_girlfriend_marketplace_discovery AS
SELECT 
    gpa.portal_id,
    gpa.tag_name,
    gpa.credit_limit,
    hj.job_id,
    hj.job_title,
    hj.job_description,
    hj.mcp_server_name,
    hj.marketplace_url,
    hj.compensation,
    hj.is_featured,
    hj.discovery_rank
FROM girlfriend_portal_access gpa
LEFT JOIN huggingface_mcp_jobs hj ON gpa.portal_id = hj.portal_id
WHERE gpa.discovery_enabled = TRUE
AND hj.job_status = 'ACTIVE'
ORDER BY hj.is_featured DESC, hj.discovery_rank ASC;

-- 5) Update girlfriend_portal_access with Hugging Face marketplace configuration
UPDATE girlfriend_portal_access
SET 
    huggingface_marketplace_url = 'https://huggingface.co/models?search=mcp-jobs',
    huggingface_mcp_enabled = TRUE,
    discovery_enabled = TRUE,
    marketplace_profile_id = 'gf_profile_001',
    job_discovery_webhook = 'https://webhook.site/huggingface-mcp-jobs',
    last_marketplace_sync = CURRENT_TIMESTAMP
WHERE tag_name = 'GIRLFRIEND';

-- 6) Seed Hugging Face MCP marketplace jobs for discovery
INSERT INTO huggingface_mcp_jobs 
(portal_id, job_title, job_description, mcp_server_name, mcp_endpoint_url, marketplace_url, required_skills, compensation, job_status, expiration_date, discovery_rank, is_featured)
VALUES
(1, 'AI Model Training Assistant', 'Help train and fine-tune large language models on Hugging Face. Remote, flexible hours. Great for learning ML.', 'huggingface-training-mcp', 'https://api.huggingface.co/mcp/training', 'https://huggingface.co/jobs/model-training-001', 'Python, PyTorch, ML fundamentals', 5000.00, 'ACTIVE', '2026-06-01', 1, TRUE),
(1, 'NLP Pipeline Developer', 'Develop and optimize NLP processing pipelines. Competitive pay. Opportunity to work with cutting-edge models.', 'huggingface-nlp-mcp', 'https://api.huggingface.co/mcp/nlp', 'https://huggingface.co/jobs/nlp-dev-001', 'Python, NLP, Transformers', 4500.00, 'ACTIVE', '2026-05-30', 2, TRUE),
(1, 'Model Repository Manager', 'Manage and organize model repositories. Great administrative opportunity. $3000 + benefits.', 'huggingface-repo-mcp', 'https://api.huggingface.co/mcp/repos', 'https://huggingface.co/jobs/repo-mgmt-001', 'Organization, GitHub, Documentation', 3000.00, 'ACTIVE', '2026-05-25', 3, FALSE),
(1, 'Dataset Curator', 'Curate and validate datasets for machine learning projects. Part-time available. $2500-4000.', 'huggingface-dataset-mcp', 'https://api.huggingface.co/mcp/datasets', 'https://huggingface.co/jobs/dataset-001', 'Data analysis, Quality assurance', 3500.00, 'ACTIVE', '2026-06-15', 4, FALSE);

-- 7) Create function for girlfriend job discovery
CREATE OR REPLACE FUNCTION discover_girlfriend_jobs(p_portal_id INTEGER)
RETURNS TABLE(job_id INTEGER, job_title VARCHAR, compensation DECIMAL, marketplace_url VARCHAR) AS $$
BEGIN
    RETURN QUERY
    SELECT hj.job_id, hj.job_title, hj.compensation, hj.marketplace_url
    FROM huggingface_mcp_jobs hj
    JOIN girlfriend_portal_access gpa ON hj.portal_id = gpa.portal_id
    WHERE gpa.portal_id = p_portal_id
    AND gpa.discovery_enabled = TRUE
    AND hj.job_status = 'ACTIVE'
    AND hj.expiration_date > CURRENT_TIMESTAMP
    ORDER BY hj.is_featured DESC, hj.discovery_rank ASC;
END;
$$ LANGUAGE plpgsql;

-- 8) Create function to apply for marketplace jobs
CREATE OR REPLACE FUNCTION apply_for_girlfriend_job(
    p_job_id INTEGER,
    p_portal_id INTEGER,
    p_applicant_name VARCHAR,
    p_applicant_email VARCHAR
)
RETURNS TEXT AS $$
DECLARE
    v_app_id INTEGER;
BEGIN
    INSERT INTO huggingface_marketplace_applications 
    (job_id, portal_id, applicant_name, applicant_email, application_status)
    VALUES (p_job_id, p_portal_id, p_applicant_name, p_applicant_email, 'PENDING')
    RETURNING app_id INTO v_app_id;
    
    RETURN 'Application submitted successfully. Application ID: ' || v_app_id;
END;
$$ LANGUAGE plpgsql;

-- 9) Display updated girlfriend portal configuration
SELECT 
    'Girlfriend Portal Hugging Face MCP Configuration' AS setup_status,
    portal_id,
    tag_name,
    huggingface_marketplace_url,
    huggingface_mcp_enabled,
    discovery_enabled,
    marketplace_profile_id,
    last_marketplace_sync
FROM girlfriend_portal_access
WHERE tag_name = 'GIRLFRIEND';

-- 10) Show available jobs for girlfriends
SELECT 'Hugging Face MCP Marketplace Jobs - Job Listings' AS job_marketplace;
SELECT * FROM v_girlfriend_marketplace_discovery ORDER BY discovery_rank;

-- 11) Sample application trigger
SELECT apply_for_girlfriend_job(1, 1, 'Example Applicant', 'applicant@example.com') AS application_result;