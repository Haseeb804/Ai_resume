
-- Users table
CREATE TABLE users (
    id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    firebase_uid NVARCHAR(255) NOT NULL UNIQUE,
    email NVARCHAR(255) NOT NULL UNIQUE,
    full_name NVARCHAR(255) NOT NULL,
    phone NVARCHAR(20),
    location NVARCHAR(255),
    linkedin_url NVARCHAR(500),
    github_url NVARCHAR(500),
    profile_picture_url NVARCHAR(500),
    summary NVARCHAR(MAX),
    skills NVARCHAR(MAX),  -- Stores JSON array of skills
    experience NVARCHAR(MAX),  -- Stores JSON array of experience entries
    education NVARCHAR(MAX),  -- Stores JSON array of education entries
    projects NVARCHAR(MAX),  -- Stores JSON array of project entries
    languages NVARCHAR(MAX),  -- Stores JSON array of language entries
    certifications NVARCHAR(MAX),  -- Stores JSON array of certification entries
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    updated_at DATETIME NOT NULL DEFAULT GETDATE(),
    profile_completed BIT NOT NULL DEFAULT 0
);
GO

-- Create index on firebase_uid for faster lookups
CREATE INDEX idx_users_firebase_uid ON users(firebase_uid);
GO

-- Templates table
CREATE TABLE templates (
    id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    name NVARCHAR(255) NOT NULL,
    description NVARCHAR(MAX),
    category NVARCHAR(100),
    template_data NVARCHAR(MAX) NOT NULL,  -- Stores JSON template data
    is_active BIT NOT NULL DEFAULT 1,
    popularity_score INT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    updated_at DATETIME NOT NULL DEFAULT GETDATE(),
    created_by UNIQUEIDENTIFIER,
    is_editable BIT NOT NULL DEFAULT 1
);
GO



-- Drop the index first (if it exists)
DROP INDEX idx_templates_category ON templates;
GO

-- Drop the resumes table
DROP TABLE resumes;
GO


CREATE TABLE resumes (
    id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    user_id UNIQUEIDENTIFIER NOT NULL,
    title NVARCHAR(255) NOT NULL,
    template_id NVARCHAR(100) NOT NULL DEFAULT 'professional',
    content NVARCHAR(MAX) NOT NULL,  -- Stores JSON resume content
    prompt NVARCHAR(MAX),  -- User's original prompt for this resume
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    updated_at DATETIME NOT NULL DEFAULT GETDATE(),
    is_draft BIT NOT NULL DEFAULT 1,
    -- Remove job_role and company_name columns
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Add index for better performance
CREATE INDEX IX_resumes_user_id ON resumes(user_id);
CREATE INDEX IX_resumes_created_at ON resumes(created_at DESC);


-- Create index on user_id for faster user resume queries
CREATE INDEX idx_resumes_user_id ON resumes(user_id);
GO

-- Analytics table
CREATE TABLE analytics (
    id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    user_id UNIQUEIDENTIFIER NOT NULL,
    action NVARCHAR(100) NOT NULL,
    data NVARCHAR(MAX),  -- Stores JSON analytics data
    timestamp DATETIME NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
GO

-- Create index on user_id and action for analytics queries
CREATE INDEX idx_analytics_user_action ON analytics(user_id, action);
GO

-- Chat history table
CREATE TABLE chat_history (
    id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    user_id UNIQUEIDENTIFIER NOT NULL,
    message NVARCHAR(MAX) NOT NULL,
    response NVARCHAR(MAX),
    message_type NVARCHAR(50),  -- 'user' or 'ai'
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
GO

-- Create index on user_id for chat history queries
CREATE INDEX idx_chat_history_user_id ON chat_history(user_id);
GO

-- Sample data for templates
INSERT INTO templates (name, description, category, template_data, popularity_score)
VALUES 
('Professional', 'Clean and modern design perfect for corporate roles', 'business', '{"sections": ["header", "summary", "experience", "education", "skills"], "styles": {"font": "Arial", "colors": {"primary": "#2c3e50", "secondary": "#7f8c8d"}}}', 95),
('Creative', 'Eye-catching design for creative professionals', 'creative', '{"sections": ["header", "summary", "skills", "projects", "experience", "education"], "styles": {"font": "Helvetica", "colors": {"primary": "#e74c3c", "secondary": "#3498db"}}}', 87),
('Minimal', 'Simple and elegant design focusing on content', 'minimal', '{"sections": ["header", "experience", "education", "skills"], "styles": {"font": "Times New Roman", "colors": {"primary": "#000000", "secondary": "#666666"}}}', 92),
('Technical', 'Structured layout ideal for technical roles', 'technical', '{"sections": ["header", "summary", "skills", "experience", "projects", "education"], "styles": {"font": "Courier New", "colors": {"primary": "#34495e", "secondary": "#95a5a6"}}}', 89);
GO

select *from resumes