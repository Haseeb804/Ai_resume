# Smart Resume Builder 🚀

A smart and user-friendly resume builder application that empowers interns and fresh graduates to create impactful, professional resumes tailored to their skills, experience, and career goals using AI assistance.

## 📱 Features

### ✅ Core Features
- **Intelligent Resume Suggestions** - AI-powered content generation based on job roles and user profiles
- **Multiple Professional Templates** - Beautifully designed templates with full customization
- **One-Click PDF Export** - Export completed resumes as professional PDFs
- **LinkedIn Integration** - Import profile data seamlessly from LinkedIn
- **Real-Time Preview** - Live editing with instant preview
- **Google Sign-In** - Secure authentication with Google OAuth

### 🎨 UI/UX Features
- **Professional Design** - Modern, clean interface with professional color schemes
- **Smooth Animations** - Lottie animations and smooth transitions
- **Responsive Layout** - Optimized for mobile devices
- **Dark/Light Mode** - Theme customization (planned)

### 🤖 AI-Powered Features
- **Content Generation** - Gemini AI generates tailored resume content
- **Skills Suggestions** - AI-recommended skills based on job roles
- **Profile Scoring** - Intelligent profile completion analysis
- **ATS Optimization** - Resume optimization for Applicant Tracking Systems

## 🏗️ Tech Stack

### Frontend (Flutter)
- **Framework**: Flutter 3.10+
- **State Management**: Provider
- **Navigation**: GoRouter
- **UI Components**: Custom widgets with Material Design 3
- **Animations**: Lottie, Rive, and custom animations
- **Authentication**: Firebase Auth + Google Sign-In

### Backend (Python)
- **Framework**: FastAPI
- **AI Integration**: Google Gemini API
- **Authentication**: Firebase Admin SDK
- **Database**: SQL Server + Firebase Firestore
- **PDF Generation**: ReportLab
- **API Documentation**: Swagger UI (built-in with FastAPI)

### Database & Services
- **Primary Database**: SQL Server Management Studio
- **Real-time Database**: Firebase Firestore
- **Authentication**: Firebase Auth
- **File Storage**: Firebase Storage (planned)
- **AI Services**: Google Gemini API

## 🚀 Getting Started

### Prerequisites

1. **Flutter SDK** (3.10.0 or higher)
2. **Python** (3.8 or higher)
3. **SQL Server** (LocalDB or full installation)
4. **Firebase Project** (configured)
5. **Google Gemini API Key**

### 📋 Installation

#### 1. Clone the Repository
```bash
git clone https://github.com/your-repo/smart-resume-builder.git
cd smart-resume-builder
```

#### 2. Flutter Setup

```bash
# Install Flutter dependencies
flutter pub get

# For iOS (if developing on macOS)
cd ios && pod install && cd ..

# Run the app
flutter run
```

#### 3. Backend Setup

```bash
# Navigate to backend directory
cd backend

# Create virtual environment
python -m venv venv

# Activate virtual environment
# On Windows:
venv\Scripts\activate
# On macOS/Linux:
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Start the FastAPI server
python main.py
```

The backend will be available at `http://localhost:8000`

#### 4. Database Setup

The application supports SQL Server with automatic table creation. The connection string in `backend/main.py` is configured for SQL Server LocalDB:

```python
DATABASE_URL = "mssql+pyodbc:///?odbc_connect=DRIVER={ODBC Driver 17 for SQL Server};SERVER=(localdb)\\MSSQLLocalDB;DATABASE=ResumeBuilderDB;Trusted_Connection=yes"
```

Tables will be created automatically when the backend starts.

### 🔧 Configuration

#### Firebase Configuration

1. Create a Firebase project at [Firebase Console](https://console.firebase.google.com)
2. Enable Authentication (Email/Password and Google)
3. Enable Firestore Database
4. Download configuration files:
   - `google-services.json` for Android (place in `android/app/`)
   - `GoogleService-Info.plist` for iOS (place in `ios/Runner/`)

#### API Keys

Update the following in `backend/main.py`:

```python
# Gemini API Key
GEMINI_API_KEY = "your-gemini-api-key-here"

# Firebase Admin SDK (already configured)
firebase_service_account = {
    # Your Firebase service account JSON
}
```

#### Update Backend URL

In `lib/core/services/api_service.dart`, update the base URL:

```dart
static const String baseUrl = 'http://your-backend-url:8000';
```

## 📁 Project Structure

```
smart_resume_builder/
├── lib/
│   ├── core/
│   │   ├── constants/           # App colors, themes, constants
│   │   └── services/           # API, Auth, Firebase services
│   ├── features/
│   │   ├── onboarding/         # Onboarding screens
│   │   ├── auth/              # Authentication screens
│   │   ├── dashboard/         # Main dashboard
│   │   ├── profile/           # Profile management
│   │   ├── resume_builder/    # Resume creation
│   │   ├── templates/         # Template selection
│   │   ├── suggestions/       # AI suggestions
│   │   └── settings/          # App settings
│   └── main.dart              # App entry point
├── backend/
│   ├── main.py               # FastAPI backend (single file)
│   └── requirements.txt      # Python dependencies
├── assets/
│   ├── images/               # App images
│   ├── lottie/              # Lottie animation files
│   ├── rive/                # Rive animation files
│   └── fonts/               # Custom fonts
└── README.md
```

## 🎯 Key Screens

### 1. Onboarding (4 Auto-Advancing Slides)
- Welcome and feature introduction
- Auto-advances every 1 second
- Smooth Lottie animations
- Professional color gradients

### 2. Authentication
- Email/Password login and signup
- Google Sign-In integration
- Form validation and error handling
- Animated UI elements

### 3. Dashboard
- User greeting with profile picture
- Feature cards (Profile, Resume Builder, Templates, AI Suggestions)
- Recent resumes section
- Statistics cards
- Bottom navigation with 5 tabs

### 4. Profile Management
- Complete user profile
- Skills management
- Experience and education tracking
- LinkedIn import functionality

### 5. Resume Builder
- AI-powered content generation
- Multiple template selection
- Real-time preview
- PDF export

## 🔗 API Endpoints

### Authentication
- User authentication handled by Firebase

### AI Services
- `POST /api/generate-resume` - Generate AI resume content
- `POST /api/resume-suggestions` - Get improvement suggestions
- `POST /api/optimize-resume` - Optimize existing resume
- `POST /api/skills-suggestions` - Get relevant skills
- `POST /api/profile-score` - Calculate profile score

### Utilities
- `POST /api/import-linkedin` - Import LinkedIn profile
- `POST /api/generate-pdf` - Generate PDF resume
- `GET /api/templates` - Get available templates
- `GET /api/job-roles` - Get job role suggestions

### Analytics
- `GET /api/analytics/{user_id}` - Get user analytics

## 🎨 Design System

### Colors
- **Primary**: Professional Blue (#2563EB)
- **Secondary**: Professional Green (#059669)
- **Accent**: Professional Purple (#7C3AED)
- **Background**: Clean whites and light grays
- **Text**: Professional dark grays

### Typography
- **Headers**: Poppins (Medium to Bold weights)
- **Body**: Inter (Regular to Medium weights)
- **Buttons**: Poppins Medium

### Animations
- **Onboarding**: Lottie animations with smooth transitions
- **Form Elements**: Micro-interactions with AnimatedContainer
- **Lists**: Staggered animations for better UX
- **Navigation**: Hero transitions and page animations

## 🔒 Security Features

- **Firebase Authentication** - Secure user management
- **JWT Tokens** - API authentication
- **Input Validation** - Comprehensive form validation
- **Error Handling** - Graceful error management
- **CORS Configuration** - Proper cross-origin setup

## 📱 Mobile Optimization

- **Responsive Design** - Works on all screen sizes
- **Touch Interactions** - Optimized for mobile gestures
- **Performance** - Efficient rendering and memory usage
- **Offline Support** - Basic offline functionality (planned)

## 🚀 Deployment

### Flutter App
```bash
# Build for Android
flutter build apk --release

# Build for iOS
flutter build ios --release
```

### Backend
```bash
# Using Uvicorn
uvicorn main:app --host 0.0.0.0 --port 8000

# Using Docker (create Dockerfile)
docker build -t resume-builder-backend .
docker run -p 8000:8000 resume-builder-backend
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Flutter Team** - For the amazing framework
- **Google** - For Firebase and Gemini AI services
- **FontAwesome** - For beautiful icons
- **Lottie** - For smooth animations

## 📞 Support

For support, email support@smartresumebuilder.com or join our Discord community.

## 🗺️ Roadmap

- [ ] Enhanced template editor
- [ ] Real-time collaboration
- [ ] Advanced analytics
- [ ] Mobile app optimization
- [ ] LinkedIn official API integration
- [ ] Multi-language support
- [ ] Dark mode implementation
- [ ] Offline functionality

---

**Built with ❤️ for job seekers worldwide**#   A i _ r e s u m e  
 #   A i _ r e s u m e  
 