import os
import json
import uuid
from datetime import datetime, timedelta
from typing import List, Dict, Optional, Any
from pydantic import BaseModel, Field
import logging
import time

# FastAPI and related imports
from fastapi import FastAPI, HTTPException, Depends, status, File, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from fastapi.responses import FileResponse, JSONResponse

# Database imports
import pyodbc
from sqlalchemy import create_engine, Column, String, DateTime, Text, Integer, Boolean, JSON
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker, Session
from sqlalchemy.dialects.mssql import UNIQUEIDENTIFIER

# Google Gemini AI
import google.generativeai as genai

# PDF generation
from reportlab.lib.pagesizes import letter, A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import inch
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT, TA_RIGHT

# Firebase Admin SDK
import firebase_admin
from firebase_admin import credentials, auth as firebase_auth

# Other utilities
import requests
from bs4 import BeautifulSoup
import re
from urllib.parse import urlparse
import tempfile
import io
import base64

# Initialize Firebase Admin SDK
firebase_service_account = {
    "type": "service_account",
    "project_id": "rentelease-77e8b",
    "private_key_id": "b0425f1ea80107b5c2ce7619c1c64d25b24b337d",
    "private_key": "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQC4lS1+L32dohfO\nlnapjXTH2x23/gYNwCZRfUhHNBsWvaWUrFZ8NO/y4Wy5jHsa39rJimcOaWJB/ChI\nExcIBHLeQMOScUM0H/AimCRlwcYDImsHci0flbPgfb/JoOZaaYhzuyAkeNJhfs/i\nWfEWb8+JJsiDY8930t/G1Pid+FXfht3YmwUIoa9s6THz47xuDe7nEHOd7tf4vMuX\njcAfu/UuJz1XMm7Qy+Vf2Nrk6LCTHXNLBfJtZjwOdestOOCnq3aUdmenUYxc+X8j\nKIqjQyvy5FgHqh51MwKmLYhfXirXejpbjiXsQOKS9Ifx+25FVJwhn3ESSoI5bdHM\njTjc7TeDAgMBAAECggEAWoaDJL9K1pvwHBgMA1TGYNwUQ6/4LRc/U7jjUVR7Mph5\nFCS/V7QouBAZoBiHKaN+7FgN+fHySBVQdiSyp3JzGZBeujwFLxO41GaUdzllERV4\ns1KqUbK8YM2bWVopj07xpnywI2MEHt+wOb1NsWjNumCEd3fkgMoxiJTbh7IK/5AS\nZTaIfEd+nbO4n6+cUoNpgfbhf86fVwptpg6AfbznKYhKvX3aDo279vvBxrVyrhcw\nrvUD047WzOBxFJRbSURRKdmEN0HO2hVxAasXPAHzibSs3NNT9GnzY+fKCVGGhvT2\nRJTd+pj+6YGfKNMT1ENwPsx79LuXhI1uOXn/lCo0eQKBgQDit7oftLWA1IhPDPI8\n1zKl87sLjlCzQZCd+giwDiyQvne7ng9MS5ykhqrUhgDEjj/ieGW3qrAcaQ7zH+iU\nZ1/+o8u7AKQLVBUmRUTF6U5j/BjeHpY6l0QZ5NytNrN0VJeFDsAgDvB+Y7Ulv57u\naic+XClfTTODhBJYrzpKOHhqSQKBgQDQbEkfEOYsZTfOLbJVaSotCvxleJCQ97Br\nf2+DgBB4aZbCC2SNnY3zTzpfSSwY7ZjwYQjbS01XEDZExchP7xK4UnPulNQXsH4W\nKzcLhUOBMBBa50/d3RDaSMaCIK+GX02R42TQzazl8VlZ9y5dv42f5J8gNlg6frII\nOfm45ApzawKBgQCGRAB6Hm8PKM7A4g3jch6QoVM4eMPaJQ4cQKM8gGhsICCQf/7X\nVEAkP4yT5/g0b3nuCRdUOkWpzZ4I5fC7Uq1LBH329V4xR05vJ76e5piCJh4kDUEy\n2bp/C0aVXjvQvPgu2Jl3YuGSOEJjZKQe1cb/61ylD/dd/61N0BhZNDA74QKBgDcl\nL4OkuQHuFgHbXV/z31DjozxF1hpFLsyCf0LP04vIhDb7RLOjiDdkMxGbDqvZ0alo\nQyuilOgARhuUKRfdLZrPVhU+E4/hBrte28WUkPPRf8JNiXguUZMvxjYP5+EpviBn\nhfkpMiH05atEF2R+lj5EA0ZGmrl/ZCOBE220CH/ZAoGAXSr6KzcDG6/CyXIM6oYN\nn7XcxRc4aAp64ucW52aPBMZKdD6+k9gvfgNt5NdZzRYUblsmmfoBgCFQWrIKu53u\n14FqLiblI+zxvEaYW3YHj78nesnjeklZdqQ4x5IRN0UjbiYQivLKE7YONLLBxIXH\nt37jCCHsr2zj/Sg+ek/nCRU=\n-----END PRIVATE KEY-----\n",
    "client_email": "firebase-adminsdk-fbsvc@rentelease-77e8b.iam.gserviceaccount.com",
    "client_id": "107455800412745315978",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "client_x509_cert_url": "https://www.googleapis.com/robot/v1/metadata/x509/firebase-adminsdk-fbsvc%40rentelease-77e8b.iam.gserviceaccount.com",
    "universe_domain": "googleapis.com"
}

# Initialize Firebase
try:
    cred = credentials.Certificate(firebase_service_account)
    firebase_admin.initialize_app(cred)
except Exception as e:
    print(f"Firebase initialization error: {e}")

# Configure Gemini AI - Updated with new API key and correct model
GEMINI_API_KEY = "AIzaSyDVv2a8nhjYzjlZEOnxx0ULDAFGlJhkcns"  # Your new API key
genai.configure(api_key=GEMINI_API_KEY)

DATABASE_URL = "mssql+pyodbc://DESKTOP-8BL3MIG\\SQLEXPRESS/resume_builder?driver=ODBC+Driver+17+for+SQL+Server&trusted_connection=yes"

try:
    engine = create_engine(DATABASE_URL)
    SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    Base = declarative_base()
except Exception as e:
    print(f"Database connection error: {e}")
    engine = None
    SessionLocal = None
    Base = None

# Logging configuration
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# FastAPI app initialization
app = FastAPI(
    title="Smart Resume Builder API",
    description="AI-powered resume builder backend with Gemini integration",
    version="1.0.0"
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Security
security = HTTPBearer()

# ENHANCED PYDANTIC MODELS FOR SESSION MANAGEMENT

class ChatSessionRequest(BaseModel):
    message: str
    session_id: Optional[str] = None
    user_profile: Optional[Dict[str, Any]] = Field(default_factory=dict)
    template_id: Optional[str] = "professional"
    context: Optional[Dict[str, Any]] = Field(default_factory=dict)  # Additional context

class ChatResponse(BaseModel):
    success: bool
    data: Optional[Dict[str, Any]] = None
    message: str
    session_id: str
    response_time_ms: int
    used_real_data: bool
    missing_profile_data: List[str] = Field(default_factory=list)

# Original Pydantic models
class UserProfile(BaseModel):
    full_name: str = ""
    email: str = ""
    phone: Optional[str] = None
    location: Optional[str] = None
    linkedin_url: Optional[str] = None
    portfolio_url: Optional[str] = None
    summary: Optional[str] = None
    skills: List[str] = Field(default_factory=list)
    experience: List[Dict[str, Any]] = Field(default_factory=list)
    education: List[Dict[str, Any]] = Field(default_factory=list)
    projects: List[Dict[str, Any]] = Field(default_factory=list)
    certifications: List[Dict[str, Any]] = Field(default_factory=list)
    languages: List[Dict[str, Any]] = Field(default_factory=list)
    
    @classmethod
    def from_dict(cls, data: dict):
        """Create UserProfile from dictionary, handling string lists for languages"""
        # Handle languages field - convert strings to dictionaries if needed
        languages_data = data.get('languages', [])
        if languages_data and isinstance(languages_data, list):
            # If first item is a string, convert all to dictionaries
            if languages_data and isinstance(languages_data[0], str):
                languages_data = [{"name": lang, "proficiency": "Fluent"} for lang in languages_data]
            data['languages'] = languages_data
        
        return cls(**data)

class ResumeRequest(BaseModel):
    prompt: str
    user_profile: Dict[str, Any]
    template_id: Optional[str] = "professional"
    api_key: Optional[str] = None  # Made optional since we have a default

    def to_user_profile(self) -> UserProfile:
        """Convert the flexible user_profile dict to UserProfile model"""
        # Use the from_dict method to handle string lists for languages
        return UserProfile.from_dict(self.user_profile)

class ResumeOptimizationRequest(BaseModel):
    resume_data: Dict[str, Any]
    target_job_role: str
    api_key: Optional[str] = None  # Made optional

class SuggestionsRequest(BaseModel):
    job_role: str
    user_profile: UserProfile
    api_key: Optional[str] = None  # Made optional

class SkillsSuggestionRequest(BaseModel):
    job_role: str
    api_key: Optional[str] = None  # Made optional

class ProfileScoreRequest(BaseModel):
    profile_data: UserProfile
    api_key: Optional[str] = None  # Made optional

class LinkedInImportRequest(BaseModel):
    linkedin_url: str

class PDFGenerationRequest(BaseModel):
    resume_data: Dict[str, Any]
    template_id: str

# Additional model for flexible chat requests
class ChatResumeRequest(BaseModel):
    prompt: str
    user_profile: Optional[Dict[str, Any]] = Field(default_factory=dict)
    template_id: Optional[str] = "professional"
    api_key: Optional[str] = None

    def to_user_profile(self) -> UserProfile:
        """Convert the flexible user_profile dict to UserProfile model"""
        if not self.user_profile:
            return UserProfile()
        
        # Use the from_dict method to handle string lists for languages
        return UserProfile.from_dict(self.user_profile)

# Database Models (if SQL Server is available)
if Base is not None:
    class User(Base):
        __tablename__ = "users"
        
        id = Column(UNIQUEIDENTIFIER, primary_key=True, default=uuid.uuid4)
        firebase_uid = Column(String(255), unique=True, nullable=False)
        email = Column(String(255), unique=True, nullable=False)
        full_name = Column(String(255), nullable=False)
        phone = Column(String(20))
        location = Column(String(255))
        linkedin_url = Column(String(500))
        github_url = Column(String(500))
        profile_picture_url = Column(String(500))
        summary = Column(Text)
        skills = Column(JSON)
        experience = Column(JSON)
        education = Column(JSON)
        projects = Column(JSON)
        languages = Column(JSON)
        certifications = Column(JSON)
        created_at = Column(DateTime, default=datetime.utcnow)
        updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
        profile_completed = Column(Boolean, default=False)

    class Resume(Base):
        __tablename__ = "resumes"
        
        id = Column(UNIQUEIDENTIFIER, primary_key=True, default=uuid.uuid4)
        user_id = Column(UNIQUEIDENTIFIER, nullable=False)
        title = Column(String(255), nullable=False)
        template_id = Column(String(100), nullable=False, default="professional")
        content = Column(JSON, nullable=False)
        prompt = Column(Text)
        created_at = Column(DateTime, default=datetime.utcnow)
        updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
        is_draft = Column(Boolean, default=True)

    class Template(Base):
        __tablename__ = "templates"
        
        id = Column(UNIQUEIDENTIFIER, primary_key=True, default=uuid.uuid4)
        name = Column(String(255), nullable=False)
        description = Column(Text)
        category = Column(String(100))
        template_data = Column(JSON, nullable=False)
        is_active = Column(Boolean, default=True)
        popularity_score = Column(Integer, default=0)
        created_at = Column(DateTime, default=datetime.utcnow)
        updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
        created_by = Column(UNIQUEIDENTIFIER)
        is_editable = Column(Boolean, default=True)

    class Analytics(Base):
        __tablename__ = "analytics"
        
        id = Column(UNIQUEIDENTIFIER, primary_key=True, default=uuid.uuid4)
        user_id = Column(UNIQUEIDENTIFIER, nullable=False)
        action = Column(String(100), nullable=False)
        data = Column(JSON)
        timestamp = Column(DateTime, default=datetime.utcnow)

    class ChatHistory(Base):
        __tablename__ = "chat_history"
        
        id = Column(UNIQUEIDENTIFIER, primary_key=True, default=uuid.uuid4)
        user_id = Column(UNIQUEIDENTIFIER, nullable=False)
        session_id = Column(String(255), nullable=False)
        message = Column(Text, nullable=False)
        response = Column(Text)
        message_type = Column(String(50))
        chat_metadata = Column(JSON)  # Renamed from 'metadata' to avoid SQLAlchemy reserved keyword
        response_time_ms = Column(Integer)
        created_at = Column(DateTime, default=datetime.utcnow)

    class ConversationSession(Base):
        __tablename__ = "conversation_sessions"
        
        id = Column(String(255), primary_key=True)
        user_id = Column(UNIQUEIDENTIFIER, nullable=False)
        session_title = Column(String(500))
        session_summary = Column(Text)
        message_count = Column(Integer, default=0)
        started_at = Column(DateTime, default=datetime.utcnow)
        last_activity = Column(DateTime, default=datetime.utcnow)
        is_active = Column(Boolean, default=True)

    # Create tables
    try:
        Base.metadata.create_all(bind=engine)
    except Exception as e:
        logger.error(f"Failed to create database tables: {e}")

# Dependency to get database session
def get_db():
    try:
        conn = pyodbc.connect(
            "DRIVER={ODBC Driver 17 for SQL Server};"
            "SERVER=DESKTOP-8BL3MIG\\SQLEXPRESS;"
            "DATABASE=resume_builder;"
            "Trusted_Connection=yes;"
        )
        yield conn
    except Exception as e:
        logger.error(f"Database connection error: {e}")
        raise HTTPException(status_code=500, detail="Database connection failed")
    finally:
        conn.close()

# Firebase authentication dependency
async def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(security)):
    try:
        token = credentials.credentials
        decoded_token = firebase_auth.verify_id_token(token)
        
        # Ensure we have all the necessary user information
        user_data = {
            'uid': decoded_token.get('uid'),
            'email': decoded_token.get('email'),
            'name': decoded_token.get('name', decoded_token.get('display_name', '')),
            'picture': decoded_token.get('picture', decoded_token.get('photo_url', '')),
            'email_verified': decoded_token.get('email_verified', False)
        }
        
        logger.info(f"Decoded token for UID: {user_data['uid']}")
        return user_data
    except Exception as e:
        logger.error(f"Token verification failed: {e}")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication credentials",
            headers={"WWW-Authenticate": "Bearer"},
        )

# Gemini AI helper functions
def create_gemini_model():
    # Use the newer model name that's available
    return genai.GenerativeModel('gemini-1.5-flash')

# ENHANCED AI-POWERED RESUME GENERATION WITH SESSION MANAGEMENT

@app.post("/api/chat/generate-resume-session", response_model=ChatResponse)
async def generate_resume_with_session(
    request: ChatSessionRequest, 
    current_user: dict = Depends(get_current_user), 
    db: pyodbc.Connection = Depends(get_db)
):
    """Enhanced AI-powered resume generation with session management and user profile priority"""
    start_time = time.time()
    
    try:
        logger.info(f"Processing chat request for user: {current_user['uid']}")
        
        # Get or create session
        session_id = request.session_id or str(uuid.uuid4())
        
        # Get user's latest profile data from database
        user_profile = await get_user_profile_data(current_user['uid'], db)
        
        # Merge with any profile data from request (request data takes precedence for this session)
        if request.user_profile:
            user_profile = merge_profile_data(user_profile, request.user_profile)
        
        # Save the user query to chat history
        query_id = await save_enhanced_chat_history(
            user_id=current_user['uid'],
            session_id=session_id,
            message=request.message,
            message_type="resume_generation_query",
            metadata={
                "template_id": request.template_id,
                "has_profile_data": bool(user_profile.get('full_name')),
                "context": request.context
            },
            db=db
        )
        
        # Generate resume with user profile priority
        resume_data, used_real_data, missing_data = generate_smart_resume_content(
            prompt=request.message,
            user_profile=user_profile,
            template_id=request.template_id,
            session_context=request.context
        )
        
        if not resume_data:
            raise Exception("Failed to generate resume content")
        
        # Calculate response time
        response_time = int((time.time() - start_time) * 1000)
        
        # Save the AI response to chat history
        await update_chat_history_response(
            query_id=query_id,
            response=json.dumps(resume_data),
            response_time_ms=response_time,
            metadata={
                "used_real_data": used_real_data,
                "missing_data": missing_data,
                "generated_sections": list(resume_data.keys())
            },
            db=db
        )
        
        # Update session activity
        await update_session_activity(session_id, current_user['uid'], request.message, db)
        
        logger.info(f"Resume generated successfully in {response_time}ms")
        
        return ChatResponse(
            success=True,
            data=resume_data,
            message="Resume generated successfully using your profile data" if used_real_data else "Resume generated with sample data - please update with your information",
            session_id=session_id,
            response_time_ms=response_time,
            used_real_data=used_real_data,
            missing_profile_data=missing_data
        )
        
    except Exception as e:
        response_time = int((time.time() - start_time) * 1000)
        logger.error(f"Error in generate_resume_with_session: {e}")
        
        return ChatResponse(
            success=False,
            message=f"Failed to generate resume: {str(e)}",
            session_id=session_id,
            response_time_ms=response_time,
            used_real_data=False,
            missing_profile_data=[]
        )

# ENHANCED HELPER FUNCTIONS FOR SESSION MANAGEMENT

async def get_user_profile_data(user_id: str, db: pyodbc.Connection) -> dict:
    """Get user's complete profile data from database"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            SELECT full_name, email, phone, location, linkedin_url, github_url,
                   profile_picture_url, summary, skills, experience, education,
                   projects, languages, certifications
            FROM users 
            WHERE firebase_uid = ?
        """, user_id)
        
        row = cursor.fetchone()
        
        if row:
            return {
                "full_name": row[0],
                "email": row[1],
                "phone": row[2],
                "location": row[3],
                "linkedin_url": row[4],
                "github_url": row[5],
                "profile_picture_url": row[6],
                "summary": row[7],
                "skills": json.loads(row[8]) if row[8] else [],
                "experience": json.loads(row[9]) if row[9] else [],
                "education": json.loads(row[10]) if row[10] else [],
                "projects": json.loads(row[11]) if row[11] else [],
                "languages": json.loads(row[12]) if row[12] else [],
                "certifications": json.loads(row[13]) if row[13] else []
            }
        else:
            return {}
            
    except Exception as e:
        logger.error(f"Error fetching user profile: {e}")
        return {}

def merge_profile_data(db_profile: dict, request_profile: dict) -> dict:
    """Merge database profile with request profile data"""
    merged = db_profile.copy()
    
    # Request profile data takes precedence for this session
    for key, value in request_profile.items():
        if value:  # Only merge non-empty values
            merged[key] = value
    
    return merged

async def save_enhanced_chat_history(user_id: str, session_id: str, message: str, 
                                   message_type: str, metadata: dict, db: pyodbc.Connection) -> str:
    """Save chat query to history with enhanced metadata"""
    try:
        query_id = str(uuid.uuid4())
        cursor = db.cursor()
        cursor.execute("""
            INSERT INTO chat_history (id, user_id, session_id, message, message_type, metadata, created_at)
            VALUES (?, ?, ?, ?, ?, ?, GETDATE())
        """, query_id, user_id, session_id, message, message_type, json.dumps(metadata))
        db.commit()
        return query_id
    except Exception as e:
        logger.error(f"Error saving chat history: {e}")
        return str(uuid.uuid4())

async def update_chat_history_response(query_id: str, response: str, response_time_ms: int, 
                                     metadata: dict, db: pyodbc.Connection):
    """Update chat history with AI response"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            UPDATE chat_history 
            SET response = ?, response_time_ms = ?, metadata = ?
            WHERE id = ?
        """, response, response_time_ms, json.dumps(metadata), query_id)
        db.commit()
    except Exception as e:
        logger.error(f"Error updating chat history response: {e}")

async def update_session_activity(session_id: str, user_id: str, last_message: str, db: pyodbc.Connection):
    """Update or create session activity"""
    try:
        cursor = db.cursor()
        
        # Check if session exists
        cursor.execute("SELECT id, message_count FROM conversation_sessions WHERE id = ?", session_id)
        row = cursor.fetchone()
        
        if row:
            # Update existing session
            cursor.execute("""
                UPDATE conversation_sessions 
                SET message_count = message_count + 1, last_activity = GETDATE(),
                    session_summary = ?
                WHERE id = ?
            """, last_message[:100] + "..." if len(last_message) > 100 else last_message, session_id)
        else:
            # Create new session
            session_title = f"Resume Generation - {last_message[:50]}..." if len(last_message) > 50 else f"Resume Generation - {last_message}"
            cursor.execute("""
                INSERT INTO conversation_sessions (id, user_id, session_title, session_summary, message_count, started_at, last_activity)
                VALUES (?, ?, ?, ?, 1, GETDATE(), GETDATE())
            """, session_id, user_id, session_title, last_message[:200])
        
        db.commit()
    except Exception as e:
        logger.error(f"Error updating session activity: {e}")

def generate_smart_resume_content(prompt: str, user_profile: dict, template_id: str, session_context: dict) -> tuple:
    """Generate resume content with smart user data prioritization"""
    try:
        model = create_gemini_model()
        
        # Analyze what user data we have
        profile_analysis = analyze_user_profile_completeness(user_profile)
        job_role, experience_level, key_requirements = analyze_user_prompt(prompt)
        
        # Create intelligent prompt based on available data
        ai_prompt = create_intelligent_resume_prompt(
            prompt=prompt,
            user_profile=user_profile,
            profile_analysis=profile_analysis,
            job_role=job_role,
            experience_level=experience_level,
            key_requirements=key_requirements,
            template_id=template_id,
            session_context=session_context
        )
        
        response = model.generate_content(ai_prompt)
        
        if response and response.text:
            try:
                response_text = clean_ai_response(response.text)
                result = json.loads(response_text)
                
                # Process and validate the result
                processed_result = process_ai_resume_result(result, user_profile, profile_analysis)
                
                used_real_data = profile_analysis['has_substantial_data']
                missing_data = profile_analysis['missing_critical_fields']
                
                return processed_result, used_real_data, missing_data
                
            except json.JSONDecodeError as e:
                logger.error(f"JSON parsing error: {e}")
                return create_profile_based_fallback(user_profile, job_role, profile_analysis)
        
        return create_profile_based_fallback(user_profile, job_role, profile_analysis)
        
    except Exception as e:
        logger.error(f"Error in generate_smart_resume_content: {e}")
        return create_profile_based_fallback(user_profile, job_role, {})

def analyze_user_profile_completeness(profile: dict) -> dict:
    """Analyze user profile to determine what data is available and what's missing"""
    analysis = {
        'has_basic_info': bool(profile.get('full_name') and profile.get('email')),
        'has_contact_info': bool(profile.get('phone') or profile.get('location')),
        'has_professional_summary': bool(profile.get('summary') and len(profile.get('summary', '')) > 20),
        'has_skills': len(profile.get('skills', [])) > 3,
        'has_experience': len(profile.get('experience', [])) > 0,
        'has_education': len(profile.get('education', [])) > 0,
        'has_projects': len(profile.get('projects', [])) > 0,
        'has_certifications': len(profile.get('certifications', [])) > 0,
        'skills_count': len(profile.get('skills', [])),
        'experience_count': len(profile.get('experience', [])),
        'education_count': len(profile.get('education', [])),
        'projects_count': len(profile.get('projects', [])),
        'missing_critical_fields': []
    }
    
    # Determine critical missing fields
    if not analysis['has_basic_info']:
        analysis['missing_critical_fields'].extend(['full_name', 'email'])
    if not analysis['has_professional_summary']:
        analysis['missing_critical_fields'].append('professional_summary')
    if not analysis['has_skills']:
        analysis['missing_critical_fields'].append('skills')
    if not analysis['has_experience']:
        analysis['missing_critical_fields'].append('work_experience')
    if not analysis['has_education']:
        analysis['missing_critical_fields'].append('education')
    
    # Overall assessment
    analysis['completeness_score'] = sum([
        analysis['has_basic_info'] * 20,
        analysis['has_contact_info'] * 10,
        analysis['has_professional_summary'] * 15,
        analysis['has_skills'] * 15,
        analysis['has_experience'] * 25,
        analysis['has_education'] * 10,
        analysis['has_projects'] * 5
    ])
    
    analysis['has_substantial_data'] = analysis['completeness_score'] >= 50
    analysis['profile_status'] = 'complete' if analysis['completeness_score'] >= 80 else 'partial' if analysis['completeness_score'] >= 40 else 'minimal'
    
    return analysis

def create_intelligent_resume_prompt(prompt: str, user_profile: dict, profile_analysis: dict, 
                                   job_role: str, experience_level: str, key_requirements: list, 
                                   template_id: str, session_context: dict) -> str:
    """Create an intelligent prompt based on user's profile completeness"""
    
    if profile_analysis['has_substantial_data']:
        # User has good data - focus on enhancement
        return f"""
        As an expert resume writer, enhance and optimize this user's EXISTING resume data for a {job_role} position.

        USER REQUEST: "{prompt}"
        TARGET ROLE: {job_role} ({experience_level})
        KEY REQUIREMENTS: {', '.join(key_requirements)}

        USER'S ACTUAL DATA (PRIORITY - USE THIS FIRST):
        Personal Info: {json.dumps({k: v for k, v in user_profile.items() if k in ['full_name', 'email', 'phone', 'location', 'linkedin_url']}, indent=2)}
        
        Professional Summary: {user_profile.get('summary', 'NOT PROVIDED')}
        
        Current Skills ({len(user_profile.get('skills', []))} items): {user_profile.get('skills', [])}
        
        Work Experience ({len(user_profile.get('experience', []))} entries):
        {json.dumps(user_profile.get('experience', []), indent=2)}
        
        Education ({len(user_profile.get('education', []))} entries):
        {json.dumps(user_profile.get('education', []), indent=2)}
        
        Projects ({len(user_profile.get('projects', []))} entries):
        {json.dumps(user_profile.get('projects', []), indent=2)}
        
        Certifications: {json.dumps(user_profile.get('certifications', []), indent=2)}

        INSTRUCTIONS:
        1. **USE THE USER'S REAL DATA** - This is their actual information
        2. **ENHANCE, DON'T REPLACE** - Improve descriptions, add keywords, quantify achievements
        3. **TAILOR FOR {job_role}** - Adjust language and emphasis for the target role
        4. **MAINTAIN AUTHENTICITY** - Don't create fictional experience or education
        5. **OPTIMIZE FOR ATS** - Include relevant keywords naturally

        Return a JSON resume that ENHANCES their existing data for {job_role}.
        """
    
    elif profile_analysis['completeness_score'] >= 25:
        # User has some data - work with what they have
        return f"""
        As an expert resume writer, create a resume using the user's available data and indicate what additional information is needed.

        USER REQUEST: "{prompt}"
        TARGET ROLE: {job_role}

        AVAILABLE USER DATA:
        {json.dumps(user_profile, indent=2)}
        
        MISSING CRITICAL DATA: {profile_analysis['missing_critical_fields']}

        INSTRUCTIONS:
        1. Use ALL available user data exactly as provided
        2. For missing sections, create minimal placeholders that indicate "User input needed"
        3. Don't invent work experience, education, or personal details
        4. Focus on organizing and presenting their actual information professionally
        5. Clearly indicate what data the user needs to provide

        Return a JSON resume structure that uses their real data and shows what's needed.
        """
    
    else:
        # User has minimal data - create template with clear placeholders
        return f"""
        As an expert resume consultant, create a resume template structure for {job_role} that clearly shows where the user needs to add their information.

        USER REQUEST: "{prompt}"
        TARGET ROLE: {job_role}
        
        LIMITED USER DATA: {json.dumps(user_profile, indent=2)}

        INSTRUCTIONS:
        1. Create a professional resume structure for {job_role}
        2. Use any provided user data exactly as given
        3. For missing data, use clear placeholders like "ADD_YOUR_[FIELD]_HERE"
        4. Don't create fictional work experience, education, or personal details
        5. Focus on showing the user what information they need to provide
        6. Include relevant skills and sections typical for {job_role}

        Return a JSON resume template that guides the user on what information to add.
        """

def clean_ai_response(response_text: str) -> str:
    """Clean AI response to extract valid JSON"""
    response_text = response_text.strip()
    
    # Remove markdown code blocks
    if response_text.startswith('```json'):
        response_text = response_text[7:]
    elif response_text.startswith('```'):
        response_text = response_text[3:]
    if response_text.endswith('```'):
        response_text = response_text[:-3]
    
    return response_text.strip()

def process_ai_resume_result(result: dict, user_profile: dict, profile_analysis: dict) -> dict:
    """Process and validate AI resume result to ensure user data integrity"""
    
    # Ensure user's real data is preserved
    if user_profile.get('full_name'):
        if 'personal_info' not in result:
            result['personal_info'] = {}
        result['personal_info']['full_name'] = user_profile['full_name']
    
    if user_profile.get('email'):
        if 'personal_info' not in result:
            result['personal_info'] = {}
        result['personal_info']['email'] = user_profile['email']
    
    # Preserve real experience data
    if profile_analysis['has_experience']:
        result['experience'] = user_profile['experience']
    
    # Preserve real education data
    if profile_analysis['has_education']:
        result['education'] = user_profile['education']
    
    # Preserve real projects data
    if profile_analysis['has_projects']:
        result['projects'] = user_profile['projects']
    
    # Merge skills intelligently
    if profile_analysis['has_skills']:
        ai_skills = result.get('skills', [])
        if isinstance(ai_skills, list):
            # Combine user skills with AI suggestions, prioritizing user skills
            combined_skills = user_profile['skills'].copy()
            for skill in ai_skills:
                if skill not in combined_skills:
                    combined_skills.append(skill)
            result['skills'] = combined_skills
        else:
            result['skills'] = user_profile['skills']
    
    # Add metadata about data sources
    result['_metadata'] = {
        'profile_completeness': profile_analysis['completeness_score'],
        'profile_status': profile_analysis['profile_status'],
        'used_real_data': profile_analysis['has_substantial_data'],
        'missing_fields': profile_analysis['missing_critical_fields'],
        'data_sources': {
            'personal_info': 'user_provided' if profile_analysis['has_basic_info'] else 'placeholder',
            'experience': 'user_provided' if profile_analysis['has_experience'] else 'placeholder',
            'education': 'user_provided' if profile_analysis['has_education'] else 'placeholder',
            'projects': 'user_provided' if profile_analysis['has_projects'] else 'placeholder',
            'skills': 'user_enhanced' if profile_analysis['has_skills'] else 'ai_generated'
        }
    }
    
    return result

def create_profile_based_fallback(user_profile: dict, job_role: str, profile_analysis: dict) -> tuple:
    """Create fallback resume based on user profile analysis"""
    
    resume_data = {
        "personal_info": {
            "full_name": user_profile.get('full_name', 'ADD_YOUR_NAME_HERE'),
            "email": user_profile.get('email', 'ADD_YOUR_EMAIL_HERE'),
            "phone": user_profile.get('phone', 'ADD_YOUR_PHONE_HERE'),
            "location": user_profile.get('location', 'ADD_YOUR_LOCATION_HERE'),
            "linkedin_url": user_profile.get('linkedin_url', ''),
            "portfolio_url": user_profile.get('github_url', '')
        },
        "professional_summary": user_profile.get('summary', f'ADD_YOUR_PROFESSIONAL_SUMMARY_FOR_{job_role.upper()}_HERE'),
        "skills": user_profile.get('skills', [f"ADD_RELEVANT_SKILLS_FOR_{job_role.upper()}_HERE"]),
        "experience": user_profile.get('experience', []),
        "education": user_profile.get('education', []),
        "projects": user_profile.get('projects', []),
        "certifications": user_profile.get('certifications', []),
        "languages": user_profile.get('languages', [{"name": "English", "proficiency": "Native"}]),
        "_metadata": {
            'profile_completeness': profile_analysis.get('completeness_score', 0),
            'used_real_data': profile_analysis.get('has_substantial_data', False),
            'missing_fields': profile_analysis.get('missing_critical_fields', []),
            'fallback_reason': 'AI_generation_failed'
        }
    }
    
    used_real_data = profile_analysis.get('has_substantial_data', False)
    missing_data = profile_analysis.get('missing_critical_fields', [])
    
    return resume_data, used_real_data, missing_data

# ENHANCED SESSION MANAGEMENT ENDPOINTS

@app.get("/api/chat/sessions")
async def get_chat_sessions(current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Get user's chat sessions"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            SELECT id, session_title, session_summary, message_count, started_at, last_activity, is_active
            FROM conversation_sessions 
            WHERE user_id = ? AND is_active = 1
            ORDER BY last_activity DESC
        """, current_user['uid'])
        
        rows = cursor.fetchall()
        sessions = []
        
        for row in rows:
            session = {
                "id": str(row[0]),
                "title": row[1],
                "summary": row[2],
                "message_count": row[3],
                "started_at": row[4].isoformat() if row[4] else None,
                "last_activity": row[5].isoformat() if row[5] else None,
                "is_active": row[6]
            }
            sessions.append(session)
        
        return {
            "success": True,
            "sessions": sessions,
            "total": len(sessions)
        }
    except Exception as e:
        logger.error(f"Error fetching chat sessions: {e}")
        raise HTTPException(status_code=500, detail="Failed to fetch chat sessions")

@app.get("/api/chat/sessions/{session_id}/history")
async def get_session_history(
    session_id: str, 
    current_user: dict = Depends(get_current_user), 
    db: pyodbc.Connection = Depends(get_db)
):
    """Get chat history for a specific session"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            SELECT id, message, response, message_type, metadata, response_time_ms, created_at
            FROM chat_history 
            WHERE user_id = ? AND session_id = ?
            ORDER BY created_at ASC
        """, current_user['uid'], session_id)
        
        rows = cursor.fetchall()
        history = []
        
        for row in rows:
            history_item = {
                "id": str(row[0]),
                "message": row[1],
                "response": row[2],
                "message_type": row[3],
                "metadata": json.loads(row[4]) if row[4] else {},
                "response_time_ms": row[5],
                "created_at": row[6].isoformat() if row[6] else None
            }
            history.append(history_item)
        
        return {
            "success": True,
            "session_id": session_id,
            "history": history,
            "total": len(history)
        }
    except Exception as e:
        logger.error(f"Error fetching session history: {e}")
        raise HTTPException(status_code=500, detail="Failed to fetch session history")

@app.delete("/api/chat/sessions/{session_id}")
async def delete_chat_session(
    session_id: str,
    current_user: dict = Depends(get_current_user), 
    db: pyodbc.Connection = Depends(get_db)
):
    """Delete a chat session and its history"""
    try:
        cursor = db.cursor()
        
        # Delete chat history for the session
        cursor.execute("""
            DELETE FROM chat_history 
            WHERE user_id = ? AND session_id = ?
        """, current_user['uid'], session_id)
        
        # Delete the session
        cursor.execute("""
            DELETE FROM conversation_sessions 
            WHERE id = ? AND user_id = ?
        """, session_id, current_user['uid'])
        
        db.commit()
        
        return {
            "success": True,
            "message": "Chat session deleted successfully"
        }
    except Exception as e:
        logger.error(f"Error deleting chat session: {e}")
        raise HTTPException(status_code=500, detail="Failed to delete chat session")

# ORIGINAL AI-POWERED RESUME GENERATION ENDPOINTS (MAINTAINED FOR BACKWARD COMPATIBILITY)

@app.post("/api/chat/generate-resume")
async def generate_chat_resume(request: ChatResumeRequest):
    """Enhanced AI-powered resume generation with intelligent prompt analysis"""
    try:
        logger.info(f"Generating resume with prompt: {request.prompt[:100]}...")
        
        # Convert request data to UserProfile
        user_profile = request.to_user_profile()
        
        # Generate resume content using enhanced AI
        resume_data = generate_resume_content_with_ai(request.prompt, user_profile)
        
        if not resume_data:
            logger.error("Failed to generate resume content")
            return JSONResponse(
                status_code=500,
                content={
                    "success": False,
                    "error": "Failed to generate resume content. Please try again with a more specific description."
                }
            )
        
        logger.info("Resume generated successfully")
        return {
            "success": True,
            "data": resume_data,
            "message": "Resume generated successfully",
            "template_id": request.template_id
        }
        
    except Exception as e:
        logger.error(f"Error in generate_chat_resume: {e}")
        return JSONResponse(
            status_code=500,
            content={
                "success": False,
                "error": f"An error occurred: {str(e)}"
            }
        )

@app.post("/api/generate-pdf")
async def generate_resume_pdf(request: PDFGenerationRequest):
    """Generate professional PDF from resume data"""
    try:
        logger.info(f"Generating PDF with template: {request.template_id}")
        
        # Generate unique filename
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S_%f")[:-3]
        filename = f"resume_{timestamp}.pdf"
        filepath = os.path.join(tempfile.gettempdir(), filename)
        
        # Generate PDF
        success = create_resume_pdf(request.resume_data, filepath, request.template_id)
        
        if success:
            # Return URL for PDF access
            pdf_url = f"/download/{filename}"
            logger.info(f"PDF generated successfully: {pdf_url}")
            
            return {
                "success": True,
                "pdf_url": pdf_url,
                "filename": filename,
                "message": "PDF generated successfully"
            }
        else:
            logger.error("Failed to create PDF")
            return JSONResponse(
                status_code=500,
                content={
                    "success": False,
                    "error": "Failed to generate PDF"
                }
            )
            
    except Exception as e:
        logger.error(f"Error generating PDF: {e}")
        return JSONResponse(
            status_code=500,
            content={
                "success": False,
                "error": f"PDF generation failed: {str(e)}"
            }
        )

@app.post("/api/resume-suggestions")
async def get_resume_suggestions(request: SuggestionsRequest):
    """Get AI-powered resume improvement suggestions"""
    try:
        model = create_gemini_model()
        
        prompt = f"""
        As a professional resume consultant, analyze this user profile and provide specific, actionable improvement suggestions for a {request.job_role} position.

        USER PROFILE:
        - Name: {request.user_profile.full_name or "Not provided"}
        - Summary: {request.user_profile.summary or "Not provided"}
        - Skills: {', '.join(request.user_profile.skills) if request.user_profile.skills else "Not provided"}
        - Experience: {len(request.user_profile.experience)} entries
        - Education: {len(request.user_profile.education)} entries
        - Projects: {len(request.user_profile.projects)} entries

        TARGET ROLE: {request.job_role}

        Provide 5-7 specific, actionable suggestions to improve this profile for the target role. Focus on:
        1. Missing skills or technologies
        2. Content gaps or weak areas
        3. ATS optimization opportunities
        4. Professional presentation improvements
        5. Industry-specific recommendations

        Return only a JSON array of suggestion strings:
        ["suggestion 1", "suggestion 2", "suggestion 3", ...]
        """
        
        response = model.generate_content(prompt)
        
        if response and response.text:
            try:
                # Clean response
                response_text = response.text.strip()
                if response_text.startswith('```json'):
                    response_text = response_text[7:-3]
                elif response_text.startswith('```'):
                    response_text = response_text[3:-3]
                
                suggestions = json.loads(response_text)
                
                return {
                    "success": True,
                    "suggestions": suggestions[:7],  # Limit to 7 suggestions
                    "job_role": request.job_role
                }
                
            except json.JSONDecodeError:
                # Fallback to pattern-based suggestions
                return {
                    "success": True,
                    "suggestions": get_fallback_suggestions(request.job_role, request.user_profile),
                    "job_role": request.job_role
                }
        
        return {
            "success": True,
            "suggestions": get_fallback_suggestions(request.job_role, request.user_profile),
            "job_role": request.job_role
        }
        
    except Exception as e:
        logger.error(f"Error getting suggestions: {e}")
        return {
            "success": True,
            "suggestions": get_fallback_suggestions(request.job_role, UserProfile()),
            "job_role": request.job_role
        }

@app.post("/api/skills-suggestions")
async def get_skills_suggestions(request: SkillsSuggestionRequest):
    """Get AI-powered skills suggestions for a job role"""
    try:
        model = create_gemini_model()
        
        prompt = f"""
        As a career expert, provide a comprehensive list of skills that are highly relevant and in-demand for {request.job_role} positions in 2024.

        Include:
        1. Technical skills (programming languages, tools, frameworks)
        2. Soft skills (communication, leadership, etc.)
        3. Industry-specific skills
        4. Emerging technologies relevant to the role

        Prioritize skills that appear most frequently in job postings and are valued by employers.

        Return only a JSON array of skill strings (15-20 skills):
        ["skill 1", "skill 2", "skill 3", ...]
        """
        
        response = model.generate_content(prompt)
        
        if response and response.text:
            try:
                response_text = response.text.strip()
                if response_text.startswith('```json'):
                    response_text = response_text[7:-3]
                elif response_text.startswith('```'):
                    response_text = response_text[3:-3]
                
                skills = json.loads(response_text)
                
                return {
                    "success": True,
                    "skills": skills[:20],  # Limit to 20 skills
                    "job_role": request.job_role
                }
                
            except json.JSONDecodeError:
                return {
                    "success": True,
                    "skills": get_fallback_skills(request.job_role),
                    "job_role": request.job_role
                }
        
        return {
            "success": True,
            "skills": get_fallback_skills(request.job_role),
            "job_role": request.job_role
        }
        
    except Exception as e:
        logger.error(f"Error getting skills suggestions: {e}")
        return {
            "success": True,
            "skills": get_fallback_skills(request.job_role),
            "job_role": request.job_role
        }

@app.post("/api/profile-score")
async def calculate_profile_score(request: ProfileScoreRequest):
    """Calculate comprehensive profile score with AI analysis"""
    try:
        # Calculate basic scoring metrics
        score_data = calculate_basic_profile_score(request.profile_data)
        
        # Enhance with AI analysis
        model = create_gemini_model()
        
        prompt = f"""
        As a professional resume expert, analyze this profile and provide detailed feedback:

        PROFILE DATA:
        - Name: {request.profile_data.full_name or "Missing"}
        - Email: {request.profile_data.email or "Missing"}
        - Summary: {request.profile_data.summary or "Missing"}
        - Skills: {len(request.profile_data.skills)} skills listed
        - Experience: {len(request.profile_data.experience)} positions
        - Education: {len(request.profile_data.education)} entries
        - Projects: {len(request.profile_data.projects)} projects
        - Certifications: {len(request.profile_data.certifications)} certifications

        Current calculated score: {score_data['overall_score']}/100

        Provide detailed analysis in this JSON format:
        {{
            "strengths": ["strength 1", "strength 2", "strength 3"],
            "improvements": ["improvement 1", "improvement 2", "improvement 3"],
            "next_steps": ["step 1", "step 2", "step 3"],
            "professional_tips": ["tip 1", "tip 2", "tip 3"]
        }}
        """
        
        response = model.generate_content(prompt)
        
        ai_analysis = {}
        if response and response.text:
            try:
                response_text = response.text.strip()
                if response_text.startswith('```json'):
                    response_text = response_text[7:-3]
                elif response_text.startswith('```'):
                    response_text = response_text[3:-3]
                
                ai_analysis = json.loads(response_text)
            except json.JSONDecodeError:
                pass
        
        # Merge AI analysis with calculated score
        final_result = {
            **score_data,
            "ai_analysis": ai_analysis,
            "recommendations": ai_analysis.get("improvements", score_data.get("improvements", [])),
            "professional_tips": ai_analysis.get("professional_tips", [])
        }
        
        return {
            "success": True,
            "profile_score": final_result
        }
        
    except Exception as e:
        logger.error(f"Error calculating profile score: {e}")
        return {
            "success": True,
            "profile_score": calculate_basic_profile_score(request.profile_data)
        }

@app.post("/api/optimize-resume")
async def optimize_resume_content(request: ResumeOptimizationRequest):
    """Optimize resume content for specific job role using AI"""
    try:
        model = create_gemini_model()
        
        prompt = f"""
        As an expert resume optimizer and ATS specialist, analyze and optimize this resume for a {request.target_job_role} position.

        CURRENT RESUME DATA:
        {json.dumps(request.resume_data, indent=2)}

        TARGET ROLE: {request.target_job_role}

        Optimize the resume by:
        1. Enhancing the professional summary for the target role
        2. Reordering and optimizing skills for ATS compatibility
        3. Improving experience descriptions with action verbs and quantified results
        4. Adding industry-relevant keywords
        5. Strengthening achievement statements

        Return the optimized resume in the same JSON structure with improvements clearly implemented.
        Focus on making it ATS-friendly while maintaining readability.
        """
        
        response = model.generate_content(prompt)
        
        if response and response.text:
            try:
                response_text = response.text.strip()
                if response_text.startswith('```json'):
                    response_text = response_text[7:-3]
                elif response_text.startswith('```'):
                    response_text = response_text[3:-3]
                
                optimized_resume = json.loads(response_text)
                
                return {
                    "success": True,
                    "optimized_resume": optimized_resume,
                    "target_role": request.target_job_role,
                    "message": "Resume optimized successfully for target role"
                }
                
            except json.JSONDecodeError:
                return {
                    "success": False,
                    "error": "Failed to parse optimized resume content"
                }
        
        return {
            "success": False,
            "error": "Failed to generate optimized content"
        }
        
    except Exception as e:
        logger.error(f"Error optimizing resume: {e}")
        return JSONResponse(
            status_code=500,
            content={
                "success": False,
                "error": f"Optimization failed: {str(e)}"
            }
        )

# ENHANCED AI HELPER FUNCTIONS

def generate_resume_content_with_ai(prompt: str, user_profile: UserProfile):
    """Enhanced AI resume generation with intelligent prompt analysis"""
    try:
        model = create_gemini_model()
        
        # Analyze the prompt to understand requirements
        job_role, experience_level, key_requirements = analyze_user_prompt(prompt)
        
        # Create comprehensive AI prompt
        full_prompt = f"""
        As an expert resume writer and career coach, create a complete professional resume based on this request:

        USER REQUEST: "{prompt}"
        
        ANALYSIS:
        - Target Role: {job_role}
        - Experience Level: {experience_level}
        - Key Requirements: {', '.join(key_requirements)}

        AVAILABLE USER DATA:
        - Name: {user_profile.full_name or "Not provided"}
        - Email: {user_profile.email or "Not provided"}  
        - Phone: {user_profile.phone or "Not provided"}
        - Location: {user_profile.location or "Not provided"}
        - Current Summary: {user_profile.summary or "Not provided"}
        - Skills: {user_profile.skills or []}
        - Experience: {user_profile.experience or []}
        - Education: {user_profile.education or []}
        - Projects: {user_profile.projects or []}
        - Certifications: {user_profile.certifications or []}
        - Languages: {user_profile.languages or []}

        INSTRUCTIONS:
        1. Use the user profile data and the user request to generate the resume.
        2. Only add raw or fallback data if the user profile data is missing or insufficient.
        3. Make everything specific to the {job_role} role.
        4. Use action verbs, quantified achievements, and industry keywords.
        5. Ensure ATS-friendly formatting and relevant keywords.
        6. Write in professional, engaging language.

        Return ONLY valid JSON in this exact format:
        {{
            "personal_info": {{
                "full_name": "{user_profile.full_name or 'John Smith'}",
                "email": "{user_profile.email or 'john.smith@email.com'}",
                "phone": "{user_profile.phone or '+1 (555) 123-4567'}",
                "location": "{user_profile.location or 'New York, NY'}",
                "linkedin_url": "{user_profile.linkedin_url or ''}",
                "portfolio_url": "{user_profile.portfolio_url or ''}"
            }},
            "professional_summary": "Write a compelling 3-4 sentence summary that highlights relevant experience, key skills, and career objectives specifically for {job_role}. Make it unique and tailored.",
            "skills": [
                "List 12-18 relevant skills mixing technical and soft skills for {job_role}. Include both trending and fundamental skills."
            ],
            "experience": [
                {{
                    "title": "Relevant Job Title for {job_role}",
                    "company": "Realistic Company Name",
                    "location": "City, State", 
                    "duration": "Month Year - Present or Month Year",
                    "description": "Write a comprehensive 2-3 sentence description of role responsibilities that align with {job_role}",
                    "achievements": [
                        "Quantified achievement showing impact (with numbers/percentages)",
                        "Technical accomplishment relevant to the role",
                        "Leadership or collaboration achievement",
                        "Process improvement or efficiency gain"
                    ]
                }}
            ],
            "education": [
                {{
                    "degree": "Relevant degree for {job_role}",
                    "institution": "University Name",
                    "location": "City, State",
                    "duration": "Year - Year",
                    "gpa": "3.7/4.0 (only if strong)",
                    "relevant_coursework": ["Course relevant to {job_role}", "Another relevant course"],
                    "achievements": ["Academic achievement if relevant"]
                }}
            ],
            "projects": [
                {{
                    "name": "Project name relevant to {job_role}",
                    "description": "Detailed description of project showcasing skills needed for {job_role}. Include problem solved, approach taken, and impact achieved.",
                    "technologies": ["Tech1", "Tech2", "Tech3 relevant to role"],
                    "duration": "Month Year - Month Year", 
                    "achievements": [
                        "Quantified project outcome",
                        "Technical challenge overcome"
                    ],
                    "github_url": "",
                    "live_url": "" 
                }}
            ],
            "certifications": [
                {{
                    "name": "Certification relevant to {job_role}",
                    "issuer": "Credible Issuing Organization",
                    "date": "Month Year",
                    "expiry": "Month Year (if applicable)",
                    "credential_id": "CERT123456",
                    "verification_url": ""
                }}
            ],
            "languages": [
                {{
                    "name": "English", 
                    "proficiency": "Native"
                }},
                {{
                    "name": "Additional relevant language",
                    "proficiency": "Conversational/Fluent/Professional"
                }}
            ],
            "additional_sections": {{
                "volunteer_work": [],
                "awards": []
            }}
        }}

        CRITICAL REQUIREMENTS:
        - All content must be realistic and professional
        - Tailor everything specifically to {job_role}
        - Use industry-specific terminology and keywords
        - Include quantified achievements wherever possible
        - Make descriptions detailed and specific, not generic
        - Ensure all dates and details are consistent and logical
        """
        
        response = model.generate_content(full_prompt)
        
        if response and response.text:
            try:
                # Clean the response text to ensure it's valid JSON
                response_text = response.text.strip()
                
                # Remove any markdown code blocks if present
                if response_text.startswith('```json'):
                    response_text = response_text[7:]
                elif response_text.startswith('```'):
                    response_text = response_text[3:]
                if response_text.endswith('```'):
                    response_text = response_text[:-3]
                
                result = json.loads(response_text)
                
                # Validate and ensure all required sections exist
                if not isinstance(result, dict):
                    raise ValueError("Invalid response format")
                
                # Ensure personal_info exists with proper data
                if 'personal_info' not in result:
                    result['personal_info'] = {
                        "full_name": user_profile.full_name or "John Smith",
                        "email": user_profile.email or "john.smith@email.com", 
                        "phone": user_profile.phone or "+1 (555) 123-4567",
                        "location": user_profile.location or "New York, NY",
                        "linkedin_url": user_profile.linkedin_url or "",
                        "portfolio_url": user_profile.portfolio_url or ""
                    }
                
                # Ensure other sections exist
                default_sections = {
                    'skills': [],
                    'experience': [],
                    'education': [],
                    'projects': [],
                    'certifications': [],
                    'languages': [{"name": "English", "proficiency": "Native"}]
                }
                
                for section, default_value in default_sections.items():
                    if section not in result:
                        result[section] = default_value
                
                # Add professional summary if missing
                if 'professional_summary' not in result:
                    result['professional_summary'] = f"Dedicated {job_role} with strong analytical and problem-solving skills. Proven ability to deliver high-quality results in fast-paced environments. Passionate about leveraging technology to drive business success and create meaningful impact."
                
                return result
                
            except (json.JSONDecodeError, ValueError) as e:
                logger.error(f"JSON parsing error: {e}")
                return create_enhanced_fallback_resume(user_profile, job_role, experience_level, key_requirements)
        
        return create_enhanced_fallback_resume(user_profile, job_role, experience_level, key_requirements)
            
    except Exception as e:
        logger.error(f"Gemini AI error: {e}")
        return create_enhanced_fallback_resume(user_profile, "Professional", "Mid-level", [])

def analyze_user_prompt(prompt: str):
    """Intelligent analysis of user prompt to extract job details"""
    prompt_lower = prompt.lower()
    
    # Enhanced job role detection
    job_roles = {
        'Software Engineer': ['software engineer', 'software developer', 'programmer', 'swe'],
        'Frontend Developer': ['frontend', 'front-end', 'front end', 'ui developer', 'web developer'],
        'Backend Developer': ['backend', 'back-end', 'back end', 'server side', 'api developer'],
        'Full Stack Developer': ['fullstack', 'full-stack', 'full stack'],
        'Data Scientist': ['data scientist', 'data science', 'ml engineer'],
        'Data Analyst': ['data analyst', 'data analysis', 'business intelligence'],
        'Product Manager': ['product manager', 'pm', 'product owner'],
        'Project Manager': ['project manager', 'project management', 'scrum master'],
        'DevOps Engineer': ['devops', 'dev ops', 'site reliability', 'infrastructure'],
        'UI/UX Designer': ['ui designer', 'ux designer', 'ui/ux', 'product designer'],
        'Marketing Specialist': ['marketing', 'digital marketing', 'marketing specialist'],
        'Quality Assurance': ['qa', 'quality assurance', 'test engineer', 'sdet'],
        'Business Analyst': ['business analyst', 'ba', 'systems analyst'],
        'Cybersecurity Analyst': ['cybersecurity', 'security analyst', 'infosec', 'security engineer']
    }
    
    detected_role = "Professional"
    for role, keywords in job_roles.items():
        if any(keyword in prompt_lower for keyword in keywords):
            detected_role = role
            break
    
    # Enhanced experience level detection
    experience_level = "Mid-level"
    if any(word in prompt_lower for word in ['senior', 'lead', 'principal', 'staff', '5+ years', '7+ years']):
        experience_level = "Senior"
    elif any(word in prompt_lower for word in ['junior', 'entry', 'intern', 'graduate', 'fresher', 'new grad']):
        experience_level = "Entry-level"
    elif any(word in prompt_lower for word in ['mid', 'intermediate', '2-5 years', '3-7 years']):
        experience_level = "Mid-level"
    
    # Enhanced technology/requirement extraction
    key_requirements = []
    tech_keywords = [
        'python', 'javascript', 'java', 'typescript', 'react', 'angular', 'vue',
        'node.js', 'express', 'django', 'flask', 'spring boot',
        'aws', 'azure', 'gcp', 'docker', 'kubernetes', 'terraform',
        'sql', 'mongodb', 'postgresql', 'mysql', 'redis',
        'machine learning', 'ai', 'data science', 'analytics',
        'tableau', 'power bi', 'excel', 'r', 'matlab',
        'agile', 'scrum', 'jira', 'git', 'ci/cd', 'jenkins',
        'rest api', 'graphql', 'microservices', 'cloud computing'
    ]
    
    for tech in tech_keywords:
        if tech in prompt_lower:
            key_requirements.append(tech.replace('.js', 'JS').title())
    
    return detected_role, experience_level, list(set(key_requirements))

def create_enhanced_fallback_resume(user_profile: UserProfile, job_role: str, experience_level: str, key_requirements: list):
    """Create a structured resume with enhanced content based on user intent"""
    
    # Generate meaningful professional summary
    if user_profile.summary:
        professional_summary = user_profile.summary
    else:
        if 'software' in job_role.lower() or 'developer' in job_role.lower():
            professional_summary = f"Results-driven {job_role} with expertise in modern web technologies and software development practices. Proven track record of delivering scalable applications and collaborating effectively in agile environments. Passionate about writing clean, maintainable code and staying current with emerging technologies."
        elif 'data' in job_role.lower():
            professional_summary = f"Analytical {job_role} with strong expertise in data analysis, statistical modeling, and business intelligence. Experienced in transforming complex datasets into actionable insights that drive strategic decision-making. Proficient in modern data tools and visualization techniques."
        elif 'marketing' in job_role.lower():
            professional_summary = f"Creative {job_role} with comprehensive experience in digital marketing strategies and campaign management. Proven ability to increase brand awareness, drive customer engagement, and achieve measurable ROI through data-driven marketing initiatives."
        else:
            professional_summary = f"Dedicated {job_role} with strong problem-solving abilities and a track record of delivering exceptional results. Excellent communication and collaboration skills with experience working in dynamic, fast-paced environments. Committed to continuous learning and professional growth."
    
    # Generate relevant skills based on job role and key requirements
    skills = list(set(user_profile.skills + key_requirements)) if user_profile.skills else key_requirements
    if not skills:
        if 'software' in job_role.lower() or 'developer' in job_role.lower():
            skills = [
                "JavaScript", "Python", "React", "Node.js", "HTML/CSS", "SQL", 
                "Git", "RESTful APIs", "MongoDB", "PostgreSQL", "AWS", "Docker",
                "Problem Solving", "Team Collaboration", "Agile Development", "Code Review"
            ]
        elif 'data' in job_role.lower():
            skills = [
                "Python", "SQL", "R", "Data Analysis", "Machine Learning", "Statistics",
                "Pandas", "NumPy", "Matplotlib", "Tableau", "Power BI", "Excel",
                "Critical Thinking", "Problem Solving", "Communication", "Project Management"
            ]
        elif 'marketing' in job_role.lower():
            skills = [
                "Digital Marketing", "Google Analytics", "SEO/SEM", "Social Media Marketing",
                "Content Marketing", "Email Marketing", "PPC Campaigns", "A/B Testing",
                "Creative Strategy", "Brand Management", "Communication", "Data Analysis"
            ]
        else:
            skills = [
                "Project Management", "Strategic Planning", "Data Analysis", "Communication",
                "Leadership", "Problem Solving", "Team Collaboration", "Time Management",
                "Microsoft Office", "Process Improvement", "Customer Service", "Adaptability"
            ]
    
    # Generate realistic experience if none exists
    experience_entries = user_profile.experience if user_profile.experience else []
    if not experience_entries:
        if 'software' in job_role.lower() or 'developer' in job_role.lower():
            experience_entries = [
                {
                    "title": "Software Developer",
                    "company": "TechCorp Solutions",
                    "location": "San Francisco, CA",
                    "duration": "January 2022 - Present",
                    "description": "Develop and maintain web applications using modern JavaScript frameworks and cloud technologies. Collaborate with cross-functional teams to deliver high-quality software solutions.",
                    "achievements": [
                        "Improved application performance by 35% through code optimization and database query improvements",
                        "Successfully delivered 15+ features ahead of schedule using agile development practices",
                        "Mentored 2 junior developers and conducted regular code reviews to maintain code quality",
                        "Implemented automated testing suite that reduced bug reports by 40%"
                    ]
                },
                {
                    "title": "Junior Software Developer", 
                    "company": "StartupTech Inc",
                    "location": "Austin, TX",
                    "duration": "June 2020 - December 2021",
                    "description": "Contributed to the development of customer-facing web applications and internal tools. Gained experience in full-stack development and agile methodologies.",
                    "achievements": [
                        "Developed 3 major features that increased user engagement by 25%",
                        "Collaborated with design team to implement responsive UI components",
                        "Participated in daily standups and sprint planning meetings"
                    ]
                }
            ]
        elif 'data' in job_role.lower():
            experience_entries = [
                {
                    "title": "Data Analyst",
                    "company": "DataInsights Corp",
                    "location": "New York, NY", 
                    "duration": "March 2021 - Present",
                    "description": "Analyze complex datasets to identify trends and provide actionable business insights. Create data visualizations and reports for stakeholders across multiple departments.",
                    "achievements": [
                        "Identified cost-saving opportunities worth $500K annually through data analysis",
                        "Built automated reporting dashboard that reduced manual reporting time by 60%",
                        "Collaborated with marketing team to optimize campaigns, resulting in 20% increase in ROI",
                        "Presented findings to C-level executives and influenced strategic decision-making"
                    ]
                }
            ]
        else:
            experience_entries = [
                {
                    "title": job_role,
                    "company": "Professional Services Co",
                    "location": "Chicago, IL",
                    "duration": "January 2021 - Present", 
                    "description": f"Lead initiatives and projects as a {job_role}, working closely with teams to achieve organizational objectives and deliver exceptional results.",
                    "achievements": [
                        "Successfully managed 10+ projects with 98% on-time delivery rate",
                        "Improved team efficiency by 30% through process optimization",
                        "Collaborated with cross-functional teams to achieve business goals",
                        "Received 'Employee of the Quarter' award for outstanding performance"
                    ]
                }
            ]
    
    # Generate education if none exists
    education_entries = user_profile.education if user_profile.education else []
    if not education_entries:
        if 'software' in job_role.lower() or 'developer' in job_role.lower():
            education_entries = [
                {
                    "degree": "Bachelor of Science in Computer Science",
                    "institution": "State University",
                    "location": "California, CA",
                    "duration": "2016 - 2020",
                    "gpa": "3.6/4.0",
                    "relevant_coursework": ["Data Structures", "Algorithms", "Software Engineering", "Database Systems"],
                    "achievements": ["Dean's List - 3 semesters"]
                }
            ]
        elif 'data' in job_role.lower():
            education_entries = [
                {
                    "degree": "Bachelor of Science in Statistics",
                    "institution": "University of Analytics",
                    "location": "Boston, MA", 
                    "duration": "2017 - 2021",
                    "gpa": "3.7/4.0",
                    "relevant_coursework": ["Statistical Analysis", "Data Mining", "Machine Learning", "Business Analytics"],
                    "achievements": ["Statistics Department Honor Roll"]
                }
            ]
        else:
            education_entries = [
                {
                    "degree": "Bachelor of Business Administration",
                    "institution": "Business University",
                    "location": "Texas, TX",
                    "duration": "2017 - 2021", 
                    "gpa": "3.5/4.0",
                    "relevant_coursework": ["Project Management", "Strategic Planning", "Business Analytics", "Leadership"],
                    "achievements": ["Business Honor Society Member"]
                }
            ]
    
    # Generate projects if none exist
    projects_entries = user_profile.projects if user_profile.projects else []
    if not projects_entries:
        if 'software' in job_role.lower() or 'developer' in job_role.lower():
            projects_entries = [
                {
                    "name": "E-Commerce Web Application",
                    "description": "Developed a full-stack e-commerce platform with user authentication, shopping cart functionality, and payment integration. Implemented responsive design and optimized for performance.",
                    "technologies": ["React", "Node.js", "MongoDB", "Stripe API", "CSS3"],
                    "duration": "September 2023 - November 2023",
                    "achievements": [
                        "Successfully processed 100+ test transactions",
                        "Achieved 95+ PageSpeed score for performance optimization"
                    ],
                    "github_url": "",
                    "live_url": ""
                },
                {
                    "name": "Task Management Dashboard",
                    "description": "Built a collaborative task management application with real-time updates, user roles, and project tracking capabilities. Focused on intuitive UX design and data visualization.",
                    "technologies": ["Vue.js", "Express.js", "PostgreSQL", "Socket.io", "Chart.js"],
                    "duration": "June 2023 - August 2023",
                    "achievements": [
                        "Implemented real-time collaboration for 50+ concurrent users",
                        "Created interactive data visualizations for project analytics"
                    ],
                    "github_url": "",
                    "live_url": ""
                }
            ]
        elif 'data' in job_role.lower():
            projects_entries = [
                {
                    "name": "Customer Behavior Analysis",
                    "description": "Analyzed customer purchase patterns using machine learning algorithms to identify high-value customer segments and predict churn. Created interactive dashboards for stakeholder reporting.",
                    "technologies": ["Python", "Pandas", "Scikit-learn", "Tableau", "SQL"],
                    "duration": "April 2023 - July 2023",
                    "achievements": [
                        "Identified customer segments with 85% accuracy",
                        "Reduced customer churn prediction error by 25%"
                    ],
                    "github_url": "",
                    "live_url": ""
                }
            ]
    
    # Generate certifications
    certifications_entries = user_profile.certifications if user_profile.certifications else []
    if not certifications_entries:
        if 'software' in job_role.lower() or 'developer' in job_role.lower():
            certifications_entries = [
                {
                    "name": "AWS Certified Developer - Associate",
                    "issuer": "Amazon Web Services",
                    "date": "March 2023",
                    "expiry": "March 2026",
                    "credential_id": "AWS-DEV-2023-001",
                    "verification_url": ""
                }
            ]
        elif 'data' in job_role.lower():
            certifications_entries = [
                {
                    "name": "Google Data Analytics Professional Certificate",
                    "issuer": "Google",
                    "date": "January 2023", 
                    "expiry": "",
                    "credential_id": "GOOGLE-DA-2023-001",
                    "verification_url": ""
                }
            ]
    
    return {
        "personal_info": {
            "full_name": user_profile.full_name or "John Smith",
            "email": user_profile.email or "john.smith@email.com",
            "phone": user_profile.phone or "+1 (555) 123-4567", 
            "location": user_profile.location or "New York, NY",
            "linkedin_url": user_profile.linkedin_url or "",
            "portfolio_url": user_profile.portfolio_url or ""
        },
        "professional_summary": professional_summary,
        "skills": skills,
        "experience": experience_entries,
        "education": education_entries, 
        "projects": projects_entries,
        "certifications": certifications_entries,
        "languages": user_profile.languages if user_profile.languages else [
            {"name": "English", "proficiency": "Native"}
        ],
        "additional_sections": {
            "volunteer_work": [],
            "awards": []
        }
    }

def create_resume_pdf(resume_data: dict, filepath: str, template_id: str) -> bool:
    """Create professional PDF from resume data"""
    try:
        doc = SimpleDocTemplate(filepath, pagesize=A4)
        styles = getSampleStyleSheet()
        story = []
        
        # Create custom styles
        title_style = ParagraphStyle(
            'CustomTitle',
            parent=styles['Heading1'],
            fontSize=24,
            spaceAfter=12,
            textColor=colors.HexColor('#2E86AB'),
            alignment=TA_CENTER
        )
        
        heading_style = ParagraphStyle(
            'CustomHeading',
            parent=styles['Heading2'],
            fontSize=14,
            spaceAfter=8,
            textColor=colors.HexColor('#2E86AB'),
            borderWidth=1,
            borderColor=colors.HexColor('#2E86AB'),
            borderPadding=5
        )
        
        # Personal Information
        personal_info = resume_data.get('personal_info', {})
        if personal_info.get('full_name'):
            story.append(Paragraph(personal_info['full_name'], title_style))
            
            contact_info = []
            if personal_info.get('email'):
                contact_info.append(personal_info['email'])
            if personal_info.get('phone'):
                contact_info.append(personal_info['phone'])
            if personal_info.get('location'):
                contact_info.append(personal_info['location'])
            if personal_info.get('linkedin_url'):
                contact_info.append(personal_info['linkedin_url'])
                
            if contact_info:
                story.append(Paragraph(' | '.join(contact_info), styles['Normal']))
                story.append(Spacer(1, 12))
        
        # Professional Summary
        if resume_data.get('professional_summary'):
            story.append(Paragraph('PROFESSIONAL SUMMARY', heading_style))
            story.append(Paragraph(resume_data['professional_summary'], styles['Normal']))
            story.append(Spacer(1, 12))
        
        # Skills
        if resume_data.get('skills'):
            story.append(Paragraph('CORE SKILLS', heading_style))
            skills_text = ' • '.join(resume_data['skills'])
            story.append(Paragraph(skills_text, styles['Normal']))
            story.append(Spacer(1, 12))
        
        # Experience
        if resume_data.get('experience'):
            story.append(Paragraph('PROFESSIONAL EXPERIENCE', heading_style))
            for exp in resume_data['experience']:
                # Job title and company
                job_header = f"<b>{exp.get('title', 'Position')}</b> | {exp.get('company', 'Company')} | {exp.get('duration', 'Duration')}"
                story.append(Paragraph(job_header, styles['Normal']))
                
                if exp.get('description'):
                    story.append(Paragraph(exp['description'], styles['Normal']))
                
                # Achievements
                if exp.get('achievements'):
                    for achievement in exp['achievements']:
                        story.append(Paragraph(f"• {achievement}", styles['Normal']))
                
                story.append(Spacer(1, 8))
        
        # Education
        if resume_data.get('education'):
            story.append(Paragraph('EDUCATION', heading_style))
            for edu in resume_data['education']:
                edu_header = f"<b>{edu.get('degree', 'Degree')}</b> | {edu.get('institution', 'Institution')} | {edu.get('duration', 'Duration')}"
                story.append(Paragraph(edu_header, styles['Normal']))
                
                if edu.get('gpa'):
                    story.append(Paragraph(f"GPA: {edu['gpa']}", styles['Normal']))
                    
                story.append(Spacer(1, 8))
        
        # Projects
        if resume_data.get('projects'):
            story.append(Paragraph('KEY PROJECTS', heading_style))
            for project in resume_data['projects']:
                project_header = f"<b>{project.get('name', 'Project Name')}</b>"
                if project.get('duration'):
                    project_header += f" | {project['duration']}"
                story.append(Paragraph(project_header, styles['Normal']))
                
                if project.get('description'):
                    story.append(Paragraph(project['description'], styles['Normal']))
                
                if project.get('technologies'):
                    tech_text = f"Technologies: {', '.join(project['technologies'])}"
                    story.append(Paragraph(tech_text, styles['Normal']))
                
                if project.get('achievements'):
                    for achievement in project['achievements']:
                        story.append(Paragraph(f"• {achievement}", styles['Normal']))
                
                story.append(Spacer(1, 8))
        
        # Certifications
        if resume_data.get('certifications'):
            story.append(Paragraph('CERTIFICATIONS', heading_style))
            for cert in resume_data['certifications']:
                cert_text = f"<b>{cert.get('name', 'Certification')}</b> | {cert.get('issuer', 'Issuer')}"
                if cert.get('date'):
                    cert_text += f" | {cert['date']}"
                story.append(Paragraph(cert_text, styles['Normal']))
                story.append(Spacer(1, 4))
        
        # Languages
        if resume_data.get('languages'):
            story.append(Paragraph('LANGUAGES', heading_style))
            lang_list = []
            for lang in resume_data['languages']:
                if isinstance(lang, dict):
                    lang_text = f"{lang.get('name', 'Language')} ({lang.get('proficiency', 'Proficient')})"
                else:
                    lang_text = str(lang)
                lang_list.append(lang_text)
            story.append(Paragraph(' • '.join(lang_list), styles['Normal']))
        
        # Build PDF
        doc.build(story)
        return True
        
    except Exception as e:
        logger.error(f"Error creating PDF: {e}")
        return False

def get_fallback_suggestions(job_role: str, user_profile: UserProfile):
    """Generate fallback suggestions based on job role and profile analysis"""
    suggestions = []
    
    # Basic profile completeness
    if not user_profile.full_name:
        suggestions.append("Add your full name to complete your professional identity")
    
    if not user_profile.summary or len(user_profile.summary) < 50:
        suggestions.append(f"Create a compelling professional summary tailored for {job_role} positions")
    
    if len(user_profile.skills) < 8:
        suggestions.append(f"Add more relevant technical and soft skills for {job_role} roles")
    
    if len(user_profile.experience) < 2:
        suggestions.append("Include more work experience entries with quantified achievements")
    
    if len(user_profile.projects) == 0:
        suggestions.append("Add relevant projects to showcase your practical skills and experience")
    
    # Role-specific suggestions
    role_suggestions = {
        'Software Engineer': [
            "Include specific programming languages and frameworks you've worked with",
            "Add GitHub profile or portfolio URL to showcase your code",
            "Quantify your impact with metrics (performance improvements, bugs fixed, etc.)"
        ],
        'Data Analyst': [
            "Highlight experience with data visualization tools like Tableau or Power BI",
            "Include specific examples of insights or recommendations you've provided",
            "Add relevant certifications in analytics or statistical tools"
        ],
        'Marketing Specialist': [
            "Include campaign results and ROI metrics you've achieved",
            "Add experience with marketing automation and analytics tools",
            "Highlight multi-channel marketing experience"
        ]
    }
    
    suggestions.extend(role_suggestions.get(job_role, [
        "Tailor your experience descriptions to highlight achievements over responsibilities",
        "Include industry-relevant keywords to improve ATS compatibility",
        "Add professional certifications to strengthen your credentials"
    ]))
    
    return suggestions[:7]

def get_fallback_skills(job_role: str):
    """Get fallback skills for when AI fails"""
    if 'software' in job_role.lower() or 'developer' in job_role.lower():
        return ["Python", "JavaScript", "SQL", "Git", "Problem Solving", "Communication"]
    elif 'data' in job_role.lower():
        return ["Python", "SQL", "Data Analysis", "Machine Learning", "Statistics", "Communication"]
    else:
        return ["Communication", "Problem Solving", "Teamwork", "Leadership", "Project Management"]

def calculate_basic_profile_score(profile: UserProfile):
    """Calculate basic profile completeness score"""
    score = 0
    strengths = []
    improvements = []
    
    # Basic info scoring (30 points)
    if profile.full_name:
        score += 10
        strengths.append("Complete name provided")
    else:
        improvements.append("Add your full name")
            
    if profile.email:
        score += 10
        strengths.append("Contact email provided")
    else:
        improvements.append("Add your email address")
            
    if profile.phone:
        score += 5
        strengths.append("Phone number provided")
    else:
        improvements.append("Add your phone number")
            
    if profile.location:
        score += 5
        strengths.append("Location information provided")
    else:
        improvements.append("Add your location")
    
    # Professional content (70 points)
    if profile.summary:
        score += 15
        strengths.append("Professional summary included")
    else:
        improvements.append("Add a professional summary")
            
    skill_score = min(20, len(profile.skills) * 2)
    score += skill_score
    if skill_score >= 10:
        strengths.append(f"Good skills coverage ({len(profile.skills)} skills)")
    else:
        improvements.append("Add more relevant skills")
            
    exp_score = min(25, len(profile.experience) * 8)
    score += exp_score
    if exp_score >= 16:
        strengths.append(f"Solid experience history ({len(profile.experience)} entries)")
    else:
        improvements.append("Add more work experience details")
            
    edu_score = min(10, len(profile.education) * 5)
    score += edu_score
    if edu_score >= 5:
        strengths.append("Education information included")
    else:
        improvements.append("Add your education background")
        
    return {
        "overall_score": min(100, score),
        "breakdown": {
            "completeness": min(100, score),
            "relevance": 75,
            "professionalism": 80
        },
        "strengths": strengths,
        "improvements": improvements,
        "next_steps": improvements[:3] if improvements else ["Your profile looks complete!"]
    }

# ORIGINAL ENDPOINTS (MAINTAINED FOR BACKWARD COMPATIBILITY)

@app.get("/")
async def root():
    return {"message": "Smart Resume Builder API", "status": "running", "version": "1.0.0"}

@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "timestamp": datetime.utcnow().isoformat(),
        "services": {
            "database": "connected" if SessionLocal else "unavailable",
            "firebase": "connected",
            "gemini": "connected",
            "api_version": "1.0.0"
        },
        "gemini_model": "gemini-1.5-flash"
    }

# User Profile Endpoints
@app.get("/api/user/profile")
async def get_user_profile(current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Get user profile data"""
    try:
        logger.info(f"Fetching profile for UID: {current_user.get('uid')}")
        cursor = db.cursor()
        
        # First check if user exists by firebase_uid
        cursor.execute("""
            SELECT id, firebase_uid, email, full_name, phone, location, linkedin_url, 
                   github_url, profile_picture_url, summary, skills, experience, 
                   education, projects, languages, certifications, profile_completed,
                   created_at, updated_at
            FROM users 
            WHERE firebase_uid = ?
        """, current_user['uid'])
        
        row = cursor.fetchone()
        
        if not row:
            # Create user profile if it doesn't exist using Firebase data
            logger.info(f"User profile not found, creating new profile for UID: {current_user['uid']}")
            
            # Get user info from Firebase token
            user_email = current_user.get('email', '')
            user_name = current_user.get('name', current_user.get('display_name', ''))
            user_picture = current_user.get('picture', current_user.get('photo_url', ''))
            
            # Generate default profile picture if not available
            if not user_picture:
                # Generate using UI Avatars
                initials = ''
                if user_name:
                    name_parts = user_name.split()
                    initials = name_parts[0][0].upper() if name_parts else 'U'
                    if len(name_parts) > 1:
                        initials += name_parts[-1][0].upper()
                else:
                    initials = 'U'
                
                user_picture = f'https://ui-avatars.com/api/?name={initials}&background=6366f1&color=ffffff&size=200&font-size=0.6&rounded=true'
            
            # Insert new user into SQL database
            try:
                cursor.execute("""
                    INSERT INTO users (id, firebase_uid, email, full_name, phone, location, 
                                       linkedin_url, github_url, profile_picture_url, summary,
                                       skills, experience, education, projects, languages, 
                                       certifications, profile_completed, created_at, updated_at)
                    VALUES (NEWID(), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, GETDATE(), GETDATE())
                """, (
                    current_user['uid'], 
                    user_email, 
                    user_name or 'User',
                    None,  # phone
                    None,  # location
                    None,  # linkedin_url
                    None,  # github_url
                    user_picture,  # profile_picture_url
                    None,  # summary
                    json.dumps([]),  # skills
                    json.dumps([]),  # experience
                    json.dumps([]),  # education
                    json.dumps([]),  # projects
                    json.dumps([]),  # languages
                    json.dumps([]),  # certifications
                    False  # profile_completed
                ))
                db.commit()
                
                # Fetch the newly created user
                cursor.execute("""
                    SELECT id, firebase_uid, email, full_name, phone, location, linkedin_url, 
                           github_url, profile_picture_url, summary, skills, experience, 
                           education, projects, languages, certifications, profile_completed,
                           created_at, updated_at
                    FROM users 
                    WHERE firebase_uid = ?
                """, current_user['uid'])
                
                row = cursor.fetchone()
                
            except Exception as insert_error:
                logger.error(f"Error creating user profile in SQL: {insert_error}")
                # Return a basic profile from Firebase data if SQL insert fails
                return {
                    "success": True,
                    "profile": {
                        "firebase_uid": current_user['uid'],
                        "email": user_email,
                        "full_name": user_name or 'User',
                        "profile_picture_url": user_picture,
                        "skills": [],
                        "experience": [],
                        "education": [],
                        "projects": [],
                        "languages": [],
                        "certifications": [],
                        "profile_completed": False
                    }
                }
        
        if row:
            # Convert row to dictionary
            profile = {
                "id": str(row[0]) if row[0] else None,
                "firebase_uid": row[1],
                "email": row[2],
                "full_name": row[3],
                "phone": row[4],
                "location": row[5],
                "linkedin_url": row[6],
                "github_url": row[7],
                "profile_picture_url": row[8],
                "summary": row[9],
                "skills": json.loads(row[10]) if row[10] else [],
                "experience": json.loads(row[11]) if row[11] else [],
                "education": json.loads(row[12]) if row[12] else [],
                "projects": json.loads(row[13]) if row[13] else [],
                "languages": json.loads(row[14]) if row[14] else [],
                "certifications": json.loads(row[15]) if row[15] else [],
                "profile_completed": row[16],
                "created_at": row[17].isoformat() if row[17] else None,
                "updated_at": row[18].isoformat() if row[18] else None
            }
            
            return {
                "success": True,
                "profile": profile
            }
        else:
            raise HTTPException(status_code=404, detail="Unable to create or retrieve user profile")
            
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error fetching user profile: {e}")
        raise HTTPException(status_code=500, detail="Failed to fetch user profile")

@app.put("/api/user/profile")
async def update_user_profile(profile_data: dict, current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Update user profile data"""
    try:
        logger.info(f"Updating profile for UID: {current_user.get('uid')}")
        cursor = db.cursor()
        
        # Check if user exists
        cursor.execute("SELECT id FROM users WHERE firebase_uid = ?", current_user['uid'])
        row = cursor.fetchone()
        
        if not row:
            # Create new user profile if doesn't exist
            logger.info(f"Creating new profile for UID: {current_user['uid']}")
            
            # Generate profile picture if not provided
            profile_picture_url = profile_data.get('profile_picture_url')
            if not profile_picture_url:
                full_name = profile_data.get('full_name', 'User')
                name_parts = full_name.split()
                initials = name_parts[0][0].upper() if name_parts else 'U'
                if len(name_parts) > 1:
                    initials += name_parts[-1][0].upper()
                profile_picture_url = f'https://ui-avatars.com/api/?name={initials}&background=6366f1&color=ffffff&size=200&font-size=0.6&rounded=true'
            
            cursor.execute("""
                INSERT INTO users (id, firebase_uid, email, full_name, phone, location, 
                                   linkedin_url, github_url, profile_picture_url, summary,
                                   skills, experience, education, projects, languages, 
                                   certifications, profile_completed, created_at, updated_at)
                VALUES (NEWID(), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, GETDATE(), GETDATE())
            """, (
                current_user['uid'], 
                profile_data.get('email', current_user.get('email', '')), 
                profile_data.get('full_name', 'User'),
                profile_data.get('phone'), 
                profile_data.get('location'), 
                profile_data.get('linkedin_url'), 
                profile_data.get('github_url'),
                profile_picture_url,
                profile_data.get('summary'), 
                json.dumps(profile_data.get('skills', [])),
                json.dumps(profile_data.get('experience', [])), 
                json.dumps(profile_data.get('education', [])),
                json.dumps(profile_data.get('projects', [])), 
                json.dumps(profile_data.get('languages', [])),
                json.dumps(profile_data.get('certifications', [])), 
                profile_data.get('profile_completed', False)
            ))
        else:
            # Update existing profile
            logger.info(f"Updating existing profile for UID: {current_user['uid']}")
            
            # Generate profile picture if not provided but full_name changed
            profile_picture_url = profile_data.get('profile_picture_url')
            if not profile_picture_url and profile_data.get('full_name'):
                full_name = profile_data.get('full_name', 'User')
                name_parts = full_name.split()
                initials = name_parts[0][0].upper() if name_parts else 'U'
                if len(name_parts) > 1:
                    initials += name_parts[-1][0].upper()
                profile_picture_url = f'https://ui-avatars.com/api/?name={initials}&background=6366f1&color=ffffff&size=200&font-size=0.6&rounded=true'
            
            update_fields = []
            update_values = []
            
            if profile_data.get('full_name') is not None:
                update_fields.append("full_name = ?")
                update_values.append(profile_data.get('full_name'))
            
            if profile_data.get('phone') is not None:
                update_fields.append("phone = ?")
                update_values.append(profile_data.get('phone'))
                
            if profile_data.get('location') is not None:
                update_fields.append("location = ?")
                update_values.append(profile_data.get('location'))
                
            if profile_data.get('linkedin_url') is not None:
                update_fields.append("linkedin_url = ?")
                update_values.append(profile_data.get('linkedin_url'))
                
            if profile_data.get('github_url') is not None:
                update_fields.append("github_url = ?")
                update_values.append(profile_data.get('github_url'))
                
            if profile_picture_url:
                update_fields.append("profile_picture_url = ?")
                update_values.append(profile_picture_url)
                
            if profile_data.get('summary') is not None:
                update_fields.append("summary = ?")
                update_values.append(profile_data.get('summary'))
                
            if 'skills' in profile_data:
                update_fields.append("skills = ?")
                update_values.append(json.dumps(profile_data.get('skills', [])))
                
            if 'experience' in profile_data:
                update_fields.append("experience = ?")
                update_values.append(json.dumps(profile_data.get('experience', [])))
                
            if 'education' in profile_data:
                update_fields.append("education = ?")
                update_values.append(json.dumps(profile_data.get('education', [])))
                
            if 'projects' in profile_data:
                update_fields.append("projects = ?")
                update_values.append(json.dumps(profile_data.get('projects', [])))
                
            if 'languages' in profile_data:
                update_fields.append("languages = ?")
                update_values.append(json.dumps(profile_data.get('languages', [])))
                
            if 'certifications' in profile_data:
                update_fields.append("certifications = ?")
                update_values.append(json.dumps(profile_data.get('certifications', [])))
                
            if profile_data.get('profile_completed') is not None:
                update_fields.append("profile_completed = ?")
                update_values.append(profile_data.get('profile_completed'))
            
            # Always update the updated_at field
            update_fields.append("updated_at = GETDATE()")
            update_values.append(current_user['uid'])  # For WHERE clause
            
            if update_fields:
                sql = f"UPDATE users SET {', '.join(update_fields)} WHERE firebase_uid = ?"
                cursor.execute(sql, update_values)
        
        db.commit()
        
        return {
            "success": True,
            "message": "Profile updated successfully"
        }
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error updating user profile: {e}")
        raise HTTPException(status_code=500, detail="Failed to update user profile")

# Template Endpoints
@app.get("/api/templates")
async def get_templates(db: pyodbc.Connection = Depends(get_db)):
    """Get all available templates"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            SELECT id, name, description, category, template_data, is_active, 
                   popularity_score, created_at, updated_at, created_by, is_editable
            FROM templates 
            WHERE is_active = 1
            ORDER BY popularity_score DESC
        """)
        
        rows = cursor.fetchall()
        templates = []
        
        for row in rows:
            template = {
                "id": row[0],
                "name": row[1],
                "description": row[2],
                "category": row[3],
                "template_data": json.loads(row[4]) if row[4] else {},
                "is_active": row[5],
                "popularity_score": row[6],
                "created_at": row[7].isoformat() if row[7] else None,
                "updated_at": row[8].isoformat() if row[8] else None,
                "created_by": row[9],
                "is_editable": row[10]
            }
            templates.append(template)
        
        return {
            "success": True,
            "templates": templates,
            "total": len(templates)
        }
    except Exception as e:
        logger.error(f"Error fetching templates: {e}")
        raise HTTPException(status_code=500, detail="Failed to fetch templates")

@app.post("/api/templates")
async def create_template(template_data: dict, current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Create a new template"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            INSERT INTO templates (id, name, description, category, template_data, 
                                   is_active, popularity_score, created_at, updated_at, 
                                   created_by, is_editable)
            VALUES (NEWID(), ?, ?, ?, ?, ?, ?, GETDATE(), GETDATE(), ?, ?)
        """, template_data.get('name'), template_data.get('description'), 
            template_data.get('category'), json.dumps(template_data.get('template_data', {})),
            template_data.get('is_active', True), template_data.get('popularity_score', 0),
            current_user['uid'], template_data.get('is_editable', True))
        
        db.commit()
        
        return {
            "success": True,
            "message": "Template created successfully"
        }
    except Exception as e:
        logger.error(f"Error creating template: {e}")
        raise HTTPException(status_code=500, detail="Failed to create template")

@app.put("/api/templates/{template_id}")
async def update_template(template_id: str, template_data: dict, current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Update an existing template"""
    try:
        cursor = db.cursor()
        
        # Check if user is authorized to update this template
        cursor.execute("""
            SELECT created_by, is_editable FROM templates WHERE id = ?
        """, template_id)
        
        row = cursor.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Template not found")
        
        # Check if template is editable or user is the creator
        if not row[1] and row[0] != current_user['uid']:
            raise HTTPException(status_code=403, detail="Not authorized to edit this template")
        
        cursor.execute("""
            UPDATE templates 
            SET name = ?, description = ?, category = ?, template_data = ?, 
                is_active = ?, updated_at = GETDATE()
            WHERE id = ?
        """, template_data.get('name'), template_data.get('description'), 
            template_data.get('category'), json.dumps(template_data.get('template_data', {})),
            template_data.get('is_active', True), template_id)
        
        db.commit()
        
        return {
            "success": True,
            "message": "Template updated successfully"
        }
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error updating template: {e}")
        raise HTTPException(status_code=500, detail="Failed to update template")

# Resume Endpoints
@app.get("/api/resumes")
async def get_user_resumes(current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Get all resumes for the current user"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            SELECT id, user_id, title, template_id, content, prompt, created_at, updated_at, 
                   is_draft
            FROM resumes 
            WHERE user_id = ?
            ORDER BY updated_at DESC
        """, current_user['uid'])
        
        rows = cursor.fetchall()
        resumes = []
        
        for row in rows:
            resume = {
                "id": row[0],
                "user_id": row[1],
                "title": row[2],
                "template_id": row[3],
                "content": json.loads(row[4]) if row[4] else {},
                "prompt": row[5],
                "created_at": row[6].isoformat() if row[6] else None,
                "updated_at": row[7].isoformat() if row[7] else None,
                "is_draft": row[8]
            }
            resumes.append(resume)
        
        return {
            "success": True,
            "resumes": resumes,
            "total": len(resumes)
        }
    except Exception as e:
        logger.error(f"Error fetching resumes: {e}")
        raise HTTPException(status_code=500, detail="Failed to fetch resumes")

@app.post("/api/resumes")
async def create_resume(resume_data: dict, current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Create a new resume"""
    try:
        cursor = db.cursor()
        cursor.execute("""
            INSERT INTO resumes (id, user_id, title, template_id, content, prompt,
                                 created_at, updated_at, is_draft)
            VALUES (NEWID(), ?, ?, ?, ?, ?, GETDATE(), GETDATE(), ?)
        """, current_user['uid'], resume_data.get('title', 'Untitled Resume'), 
            resume_data.get('template_id', 'professional'), json.dumps(resume_data.get('content', {})),
            resume_data.get('prompt'), resume_data.get('is_draft', True))
        
        db.commit()
        
        return {
            "success": True,
            "message": "Resume created successfully"
        }
    except Exception as e:
        logger.error(f"Error creating resume: {e}")
        raise HTTPException(status_code=500, detail="Failed to create resume")

@app.put("/api/resumes/{resume_id}")
async def update_resume(resume_id: str, resume_data: dict, current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Update an existing resume"""
    try:
        cursor = db.cursor()
        
        # Check if user owns this resume
        cursor.execute("""
            SELECT user_id FROM resumes WHERE id = ?
        """, resume_id)
        
        row = cursor.fetchone()
        if not row or row[0] != current_user['uid']:
            raise HTTPException(status_code=403, detail="Not authorized to edit this resume")
        
        cursor.execute("""
            UPDATE resumes 
            SET title = ?, template_id = ?, content = ?, prompt = ?, updated_at = GETDATE(), 
                is_draft = ?
            WHERE id = ?
        """, resume_data.get('title'), resume_data.get('template_id'), 
            json.dumps(resume_data.get('content', {})), resume_data.get('prompt'), 
            resume_data.get('is_draft', True), resume_id)
        
        db.commit()
        
        return {
            "success": True,
            "message": "Resume updated successfully"
        }
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error updating resume: {e}")
        raise HTTPException(status_code=500, detail="Failed to update resume")

@app.delete("/api/resumes/{resume_id}")
async def delete_resume(resume_id: str, current_user: dict = Depends(get_current_user), db: pyodbc.Connection = Depends(get_db)):
    """Delete a resume"""
    try:
        cursor = db.cursor()
        
        # Check if user owns this resume
        cursor.execute("""
            SELECT user_id FROM resumes WHERE id = ?
        """, resume_id)
        
        row = cursor.fetchone()
        if not row or row[0] != current_user['uid']:
            raise HTTPException(status_code=403, detail="Not authorized to delete this resume")
        
        cursor.execute("DELETE FROM resumes WHERE id = ?", resume_id)
        db.commit()
        
        return {
            "success": True,
            "message": "Resume deleted successfully"
        }
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error deleting resume: {e}")
        raise HTTPException(status_code=500, detail="Failed to delete resume")

@app.get("/api/job-roles")
async def get_job_roles(q: str = ""):
    """Get job role suggestions based on query"""
    job_roles = [
        "Software Engineer", "Frontend Developer", "Backend Developer", "Full Stack Developer",
        "Data Scientist", "Data Analyst", "Machine Learning Engineer", "DevOps Engineer",
        "Product Manager", "Project Manager", "UX Designer", "UI Designer",
        "Digital Marketing Specialist", "Content Writer", "Sales Representative",
        "Business Analyst", "Quality Assurance Engineer", "Cybersecurity Analyst"
    ]
    
    if q:
        filtered_roles = [role for role in job_roles if q.lower() in role.lower()]
    else:
        filtered_roles = job_roles
    
    return {
        "success": True,
        "job_roles": filtered_roles[:10],
        "query": q
    }

# Error handlers
@app.exception_handler(HTTPException)
async def http_exception_handler(request, exc):
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "success": False,
            "error": exc.detail,
            "status_code": exc.status_code
        }
    )

@app.exception_handler(Exception)
async def general_exception_handler(request, exc):
    logger.error(f"Unhandled exception: {exc}")
    return JSONResponse(
        status_code=500,
        content={
            "success": False,
            "error": "Internal server error",
            "status_code": 500
        }
    )

from fastapi.responses import FileResponse
from fastapi import Path

@app.get("/download/{filename}")
async def download_file(filename: str = Path(..., description="The name of the file to download")):
    """Serve generated PDF files from temp directory"""
    import tempfile
    import os

    temp_dir = tempfile.gettempdir()
    file_path = os.path.join(temp_dir, filename)

    if not os.path.isfile(file_path):
        return JSONResponse(status_code=404, content={"detail": "File not found"})

    return FileResponse(path=file_path, filename=filename, media_type='application/pdf')

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000, reload=True)
