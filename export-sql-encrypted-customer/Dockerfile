FROM gcr.io/google.com/cloudsdktool/cloud-sdk:slim
COPY export-sql-customer.sh /export-sql-customer.sh
RUN chmod +x /export-sql-customer.sh
ENTRYPOINT ["/export-sql-customer.sh"]
