FROM gcr.io/google.com/cloudsdktool/cloud-sdk:slim
COPY export-sql-auditdb.sh /export-sql-auditdb.sh
RUN chmod +x /export-sql-auditdb.sh
ENTRYPOINT ["/export-sql-auditdb.sh"]
