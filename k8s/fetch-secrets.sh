#!/bin/sh
set -eu
umask 077

aws secretsmanager get-secret-value --secret-id "$MASTER_SECRET_ARN" --query SecretString --output text > /secrets/master.json
aws secretsmanager get-secret-value --secret-id "$APP_SECRET_ARN" --query SecretString --output text > /secrets/app.json
aws secretsmanager get-secret-value --secret-id "$AUTH_SECRET_ARN" --query SecretString --output text > /secrets/auth.json
curl --fail --silent --show-error --location --output /secrets/rds-ca.pem "https://truststore.pki.rds.amazonaws.com/${AWS_REGION}/${AWS_REGION}-bundle.pem"

echo "credenciais e cadeia de certificados do RDS obtidas"
