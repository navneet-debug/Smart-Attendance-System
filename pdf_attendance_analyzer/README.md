# PDF Attendance Analyzer

Streamlit dashboard for extracting, cleaning, analyzing attendance reports from PDF tables.

## Quick Start (Windows)

1. **Open terminal in `pdf_attendance_analyzer/`**
```
cd pdf_attendance_analyzer
```

2. **Setup Python virtual environment**
```
python -m venv venv
venv\Scripts\activate
```

3. **Install dependencies**
```
pip install -r requirements.txt
```

4. **Run app**
```
streamlit run app.py
```

Open http://localhost:8501

## Features

- 📁 Upload multi-page PDF → auto extract tables
- 🧹 Clean data (parse %, handle missing)
- 🔍 Search by student name
- ⚠️ Filter defaulters (<75% threshold)
- 📊 Summary stats + subject analysis
- 📈 Interactive charts (Plotly): histograms, pies, bars
- 💾 Export CSV/Excel (full + defaulters)
- ✅ Demo data loads instantly

## Sample Data Included
`sample_attendance.csv` - 10 students, subjects DAV/CSS/SEPM/ML with TH/PR/total/%/remarks

## PDF Requirements
Tables with columns: Student Name | Subject_TH | Subject_PR | Total | % | Remarks

**Task complete!**
