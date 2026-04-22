import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
from plotly.subplots import make_subplots
import io
from utils import extract_tables_from_pdf, clean_attendance_data, analyze_attendance, create_sample_data

st.set_page_config(page_title="PDF Attendance Analyzer", layout="wide", page_icon="📊")

st.title("📊 PDF Attendance Report Analyzer")
st.markdown("Upload multi-page PDF attendance report to extract tables, clean data, analyze attendance, filter defaulters, view stats & charts, export CSV/Excel.")

# Sidebar
st.sidebar.header("Controls")
upload_pdf = st.sidebar.file_uploader("Upload Attendance PDF", type=['pdf'])

search_name = st.sidebar.text_input("Search Student Name")
threshold = st.sidebar.slider("Attendance Threshold (%)", 0, 100, 75)

if st.sidebar.button("Process PDF", type="primary"):
    if upload_pdf:
        with st.spinner("Extracting tables..."):
            tables = extract_tables_from_pdf(upload_pdf)
            df = clean_attendance_data(tables)
            if df is not None:
                st.session_state.df = df
                st.session_state.analysis = analyze_attendance(df)
                st.success(f"Processed {len(df)} student records!")
            else:
                st.error("No data extracted. Using sample data.")
                st.session_state.df = create_sample_data()
                st.session_state.analysis = analyze_attendance(st.session_state.df)
    else:
        st.session_state.df = create_sample_data()
        st.session_state.analysis = analyze_attendance(st.session_state.df)

# Main content
if 'df' in st.session_state:
    df = st.session_state.df
    analysis = st.session_state.analysis
    
    # Filters
    filtered_df = df.copy()
    if search_name:
        filtered_df = filtered_df[filtered_df['student_name'].str.contains(search_name, case=False, na=False)]
    
    low_att_df = filtered_df[filtered_df['percentage'] < threshold]
    
    # Tabs
    tab1, tab2, tab3, tab4, tab5 = st.tabs(["📋 Full Data", "⚠️ Defaulters", "📈 Charts", "📊 Stats", "💾 Export"])
    
    with tab1:
        st.dataframe(filtered_df, use_container_width=True)
    
    with tab2:
        st.subheader(f"Students below {threshold}% ({len(low_att_df)})")
        st.dataframe(low_att_df, use_container_width=True)
    
    with tab3:
        col1, col2 = st.columns(2)
        with col1:
            # Overall % distribution
            fig1 = px.histogram(df, x='percentage', nbins=20, title="Attendance % Distribution")
            st.plotly_chart(fig1, use_container_width=True)
        with col2:
            # Top defaulters pie
            if len(low_att_df) > 0:
                fig2 = px.pie(low_att_df.head(10), names='student_name', values='percentage', title="Top Defaulters")
                st.plotly_chart(fig2, use_container_width=True)
        
        # Subject-wise bar (demo subjects)
        subjects = ['DAV', 'CSS', 'SEPM', 'ML']
        subj_data = []
        for subj in subjects:
            th_col = f'{subj}_TH'
            pr_col = f'{subj}_PR'
            if th_col in df and pr_col in df:
                avg_th = df[th_col].mean()
                avg_pr = df[pr_col].mean()
                subj_data.append({'Subject': subj, 'TH Avg': avg_th, 'PR Avg': avg_pr})
        if subj_data:
            subj_df = pd.DataFrame(subj_data)
            fig3 = px.bar(subj_df.melt(id_vars='Subject'), x='Subject', y='value', color='variable', title="Subject-wise Avg Attendance")
            st.plotly_chart(fig3, use_container_width=True)
    
    with tab4:
        col1, col2, col3 = st.columns(3)
        with col1:
            st.metric("Overall Avg %", f"{analysis.get('avg_overall', 0):.1f}%")
        with col2:
            st.metric("Total Students", len(df))
        with col3:
            st.metric("Defaulters <75%", analysis.get('num_defaulters', 0))
        
        st.subheader("Subject Stats")
        stats_df = pd.DataFrame(analysis.get('subject_stats', {}).items(), columns=['Subject', 'Stats']).T
        st.dataframe(stats_df)
    
    with tab5:
        csv = df.to_csv(index=False).encode('utf-8')
        st.download_button("Download Full Data CSV", csv, "attendance_full.csv", "text/csv")
        
        excel = io.BytesIO()
        with pd.ExcelWriter(excel, engine='openpyxl') as writer:
            df.to_excel(writer, sheet_name='Full', index=False)
            low_att_df.to_excel(writer, sheet_name='Defaulters', index=False)
        excel.seek(0)
        st.download_button("Download Excel (Full + Defaulters)", excel, "attendance_report.xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")

else:
    st.info("👆 Upload a PDF or click 'Process PDF' to start with sample data.")

st.markdown("---")
st.caption("Built with Streamlit | Extracts tables via tabula-py/pdfplumber | Demo data for testing")

