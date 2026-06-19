The 00/01/02 Structure

More information on each table type will be discussed more in the relevant sections below, but high level definitions of 00, 01, and 02 tables are provided here.

00 tables
00 tables are to allow quick onboarding of data into Google Cloud Platform. To make it easy, all data types at the 00 level are strings, and all data from the source is preserved. This is as raw as the data gets. 00 tables are external
tables and get data from source files in GCS. 00 tables also enable us to more easily troubleshoot and identify issues with loading files into BigQuery.

01 tables
01 tables are where the data starts to get defined. Typically all data from the 00 table/source table is preserved, but they now have defined data types instead of just being all string type. Date fields will get date types, number fields will get int or other numeric types, and strings will stillbe strings. Apart from data type changes, no manipulation of data should occur at this stage, and metadata canbe added to the table. A typical data element added at this stage is the load_date_01 field, which is the date the data was loaded into the 01 table. Other useful metadata fields can be BigQuery pseudo columns such as _FILE_NAME, which is populated with the source file name from which the data came in from GCS. 01 tables must have a load_date_01 field added, which is a datetime data type to mark when records were inserted into the 01 table. 01 tables may initially be populated via insert scripts pulling data from 00tables or other BigQuery tables, and are updated regularly (if required) by a TF script.

02 tables
02 tables are where data gets merged and manipulated to form a table that willbest serve analyses and Tableaudashboard visualizations. A 02 table can have data from multiple 01 tables or even other 02 tables, and can containcalculations or manipulations of any number of fields. 02 tables must contain a load_date_02 datetime field that willmark when records were inserted into the 02 table.

For example, if I have a 01 table that contains the number of transactions a customer has in a given month (cust_transaction), and another 01 table that contains the cost of all of a client's transactions in that same month (cust_cost), I can derive the average cost per transaction for a client (cust_cost/cust_transaction) and include that result in my 02 table as a field (cust_avg_cost). 02 tables may initially get populated via insert scripts pulling datafrom any number of 01 or 02 tables, and are updated regularly (if required) by a TF script.

02 tables canbe more complex than just performing multiple joins and dividing two values. An example of a morecomplex 02 table is the Fraud Alert Anomalies table - which is a pipeline that consists of multiple 02 tables that were built utilizing 01 alerts data, and 01 orders data. The tables that feed in to and comprise the 02 Fraud Alert Anomalies table are:

02_fraud_anomaly_01 - contains records of each alert that fired for each submission, daily at a submission alertlevel
02_fraud_anomaly_02_firings - calculates the firing rate of each alert by day (count of alert fired/total submissions in a day)
02_fraud_anomaly_03 - calculates the day over day change in firing rate for each alert
02_fraud_anomaly_04 - calculates an IQR for each alert's day over day delta, setting an upper and lower IQR threshold to assist in anomaly detection
02_fraud_anomaly_05 - brings most of the previous tables together and compares the day over day firing rate change in an alert to the upper and lower IQR thresholds and sets an anomaly flag based on if the alert firing rateis beyond either of the thresholds
02_Fraud_anomaly_summary - summarizes the daily list of alerts that exceeded the IQR thresholds, used for a scheduled dashboard that gets e-mailed out to analysts, who then review the alert anomalies

Data Flow
There are two generic data flows, which are determined by the location of your source data:
Source file in GCS → 00 table → 01 table → 02 table
Source data in GCP → 01 table → 02 table
