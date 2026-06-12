FROM gcr.io/google.com/cloudsdktool/cloud-sdk:slim
COPY export-sql-encrypted.sh /export-sql-encrypted.sh
RUN chmod +x /export-sql-encrypted.sh
ENTRYPOINT ["/export-sql-encrypted.sh"]