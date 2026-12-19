\getenv environment ENVIRONMENT
\getenv app_username APP_USERNAME
\getenv app_password APP_PASSWORD
\getenv auth_username AUTH_USERNAME
\getenv auth_password AUTH_PASSWORD

SET client_min_messages = warning;

SELECT format('CREATE ROLE %I', :'app_username')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'app_username') \gexec

SELECT format('CREATE ROLE %I', :'auth_username')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'auth_username') \gexec

SELECT format('ALTER ROLE %I WITH LOGIN NOCREATEDB NOCREATEROLE CONNECTION LIMIT 40 PASSWORD %L', :'app_username', :'app_password') \gexec
SELECT format('ALTER ROLE %I WITH LOGIN NOCREATEDB NOCREATEROLE CONNECTION LIMIT 20 PASSWORD %L', :'auth_username', :'auth_password') \gexec

SELECT format('GRANT %I TO CURRENT_USER WITH INHERIT FALSE, SET TRUE', :'app_username')
WHERE NOT EXISTS (
  SELECT FROM pg_auth_members m
  WHERE m.roleid = :'app_username'::regrole
    AND m.member = current_user::regrole
    AND m.set_option
) \gexec

SELECT format('REVOKE ALL ON DATABASE %I FROM PUBLIC', current_database()) \gexec
SELECT format('GRANT CONNECT ON DATABASE %I TO %I, %I', current_database(), :'app_username', :'auth_username') \gexec
REVOKE ALL ON SCHEMA public FROM PUBLIC;

SELECT format('CREATE SCHEMA IF NOT EXISTS %I AUTHORIZATION %I', :'environment', :'app_username') \gexec
SELECT format('ALTER SCHEMA %I OWNER TO %I', :'environment', :'app_username') \gexec
SELECT format('SET ROLE %I', :'app_username') \gexec
SELECT format('REVOKE ALL ON SCHEMA %I FROM PUBLIC', :'environment') \gexec
SELECT format('GRANT USAGE ON SCHEMA %I TO %I', :'environment', :'auth_username') \gexec
SELECT format('GRANT SELECT ON ALL TABLES IN SCHEMA %I TO %I', :'environment', :'auth_username') \gexec
SELECT format('ALTER DEFAULT PRIVILEGES IN SCHEMA %I GRANT SELECT ON TABLES TO %I', :'environment', :'auth_username') \gexec
RESET ROLE;

SELECT format('ALTER ROLE %I SET search_path = %I', :'app_username', :'environment') \gexec
SELECT format('ALTER ROLE %I SET search_path = %I', :'auth_username', :'environment') \gexec
SELECT format('ALTER ROLE %I SET default_transaction_read_only = on', :'auth_username') \gexec

\pset footer off
SELECT n.nspname AS schema, pg_get_userbyid(n.nspowner) AS owner, n.nspacl AS privileges
FROM pg_namespace n
WHERE n.nspname = :'environment';

SELECT r.rolname AS role, r.rolcanlogin AS login, r.rolconnlimit AS connection_limit, r.rolconfig AS settings
FROM pg_roles r
WHERE r.rolname IN (:'app_username', :'auth_username')
ORDER BY r.rolname;
