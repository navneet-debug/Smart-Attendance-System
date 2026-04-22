import pandas as pd
import tabula
import pdfplumber
import io
import re
import numpy as np
from typing import List, Dict, Optional, Tuple
import streamlit as st

def extract_tables_from_pdf(pdf_file) -> List[pd.DataFrame]:
    """
    Extract tables from PDF using tabula-py (handles lattice/stream tables).
    Falls back to pdfplumber if needed.
    """
    try:
        # Use tabula to extract all tables from all pages
        tables = tabula.read_pdf(pdf_file, pages='all', multiple_tables=True, lattice=True, pandas_options={'header': None})
        if tables:
            return tables
        # Fallback to pdfplumber
        with pdfplumber.open(pdf_file) as pdf:
            all_tables = []
            for page in pdf.pages:
                page_tables = page.extract_tables()
                for table in page_tables:
                    if table:
                        df = pd.DataFrame(table[1:], columns=table[0])
                        all_tables.append(df)
            return all_tables
    except Exception as e:
        st.error(f"Error extracting tables: {str(e)}")
        return []

def clean_attendance_data(tables: List[pd.DataFrame]) -> Optional[pd.DataFrame]:
    """
    Clean and standardize attendance data.
    Assumes columns: Student Name, DAV_TH, DAV_PR, CSS_TH, etc., Total, Percentage, Remarks.
    Handles noise, converts % to numeric, fills missing.
    """
    if not tables:
        return None
    
    # Concat all tables
    df = pd.concat(tables, ignore_index=True)
    
    # Clean column names
    df.columns = df.columns.str.strip().str.lower().str.replace(r'[^a-z0-9 ]', '', regex=True)
    
    # Find student name column (likely first, contains names)
    name_col = None
    for col in df.columns:
        if df[col].dtype == 'object' and df[col].str.len().mean() > 5:
            name_col = col
            break
    if name_col is None:
        name_col = df.columns[0]
    
    # Find percentage column
    perc_col = None
    for col in df.columns:
        if 'percent' in col or '%' in str(df[col].iloc[0]):
            perc_col = col
            break
    
    # Find total attendance
    total_col = None
    for col in df.columns:
        if 'total' in col.lower():
            total_col = col
            break
    
    # Demo sample data if no real data matches expected structure
    if len(df) < 5 or 'name' not in str(name_col):
        st.warning("No valid attendance data found. Using demo data.")
        return create_sample_data()
    
    # Clean percentage
    if perc_col:
        df[perc_col] = df[perc_col].astype(str).str.replace('%', '').str.strip()
        df[perc_col] = pd.to_numeric(df[perc_col], errors='coerce')
    
    # Clean numeric columns (TH/PR)
    numeric_cols = df.select_dtypes(include=['object']).columns
    for col in numeric_cols:
        df[col] = pd.to_numeric(df[col], errors='coerce')
    
    df = df.dropna(subset=[name_col])
    df[name_col] = df[name_col].str.strip()
    
    # Rename for standard
    df = df.rename(columns={name_col: 'student_name'})
    if perc_col:
        df = df.rename(columns={perc_col: 'percentage'})
    if total_col:
        df = df.rename(columns={total_col: 'total_attendance'})
    
    return df

def create_sample_data() -> pd.DataFrame:
    """Create demo attendance data matching task description."""
    data = {
        'student_name': ['Alice Smith', 'Bob Johnson', 'Carol Davis', 'David Wilson', 'Eve Brown', 'Frank Miller', 'Grace Lee', 'Henry Taylor', 'Ivy Anderson', 'Jack Thomas'],
        'DAV_TH': [25, 28, 20, 30, 22, 18, 29, 26, 24, 27],
        'DAV_PR': [14, 12, 15, 10, 13, 16, 11, 14, 12, 13],
        'CSS_TH': [22, 25, 19, 28, 21, 17, 30, 23, 26, 24],
        'CSS_PR': [13, 11, 14, 12, 15, 10, 13, 12, 11, 14],
        'SEPM_TH': [28, 24, 22, 26, 29, 20, 25, 27, 23, 28],
        'SEPM_PR': [12, 15, 13, 11, 12, 14, 10, 13, 15, 11],
        'ML_TH': [26, 27, 23, 25, 24, 21, 28, 22, 29, 26],
        'ML_PR': [11, 13, 12, 14, 11, 12, 14, 15, 10, 13],
        'total_attendance': [151, 155, 138, 146, 147, 128, 160, 152, 150, 156],
        'percentage': [75.5, 77.5, 69.0, 73.0, 73.5, 64.0, 80.0, 76.0, 75.0, 78.0],
        'remarks': ['Good', 'Excellent', 'Defaulter', 'Good', 'Good', 'Defaulter', 'Excellent', 'Good', 'Good', 'Good']
    }
    df = pd.DataFrame(data)
    return df

def analyze_attendance(df: pd.DataFrame) -> Dict:
    """Perform analysis: overall %, low attendance, subject-wise."""
    if df.empty:
        return {}
    
    # Overall avg
    avg_perc = df['percentage'].mean()
    
    # Defaulters <75%
    defaulters = df[df['percentage'] < 75]
    
    # Subject-wise avg (sum TH/PR cols)
    subject_cols = [col for col in df.columns if '_TH' in col or '_PR' in col]
    subject_stats = {}
    for col in subject_cols:
        subject = col.split('_')[0]
        if subject not in subject_stats:
            subject_stats[subject] = {'avg_perc': np.nan}
        # Simplified avg attendance per subject
        subject_stats[subject]['avg_att'] = df[col].mean()
    
    return {
        'avg_overall': avg_perc,
        'num_defaulters': len(defaulters),
        'defaulters': defaulters,
        'subject_stats': subject_stats
    }

