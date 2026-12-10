# Import a bacpac

A checklist for importing a `.bacpac` file, usually a copy of a test or production database, into the owner's local SQL Server, from the command line instead of the Management Studio wizard. Each person's local values are in the workspace profile (`AGENTS.md` at the top of the workspace), section `## Local databases`: one row per person from `Who works here`, with the server name and the path of `SqlPackage.exe`.

The import only ever creates a new database. A database that already exists on the server is left as it is, whatever its name and however it got there.

## Steps

1. **Read the owner's row** in `## Local databases`. When the section or the row is missing, look on the machine: `SqlPackage.exe` on the `PATH`, under `C:\Program Files\Microsoft SQL Server\*\DAC\bin\`, or in a Visual Studio installation (`Common7\IDE\Extensions\Microsoft\SQLDB\DAC\`); the SQL Server services (`Get-Service MSSQL*`) give the instance (`MSSQLSERVER` is `.`, `MSSQL$<name>` is `.\<name>`). Without `SqlPackage.exe`, give the owner the install command: `dotnet tool install -g microsoft.sqlpackage`. Show the values found and, after the owner confirms them, write the row into the profile.
2. **Check the file**: the path exists and ends in `.bacpac`. Note its size; a file of several gigabytes takes tens of minutes.
3. **Ask for the name** of the new database through the interactive choice tool, every time, even when the request already suggests one. The recommended option is the file name without the extension and without characters other than letters, digits and `_`; the owner types another one under "Other".
4. **Check the name** on the server, with Windows authentication: `sqlcmd -S <server> -E -C -h -1 -W -Q "SET NOCOUNT ON; SELECT DB_ID(N'<name>')"`. `NULL` means the name is free. Any other value means the database exists: tell the owner that `<name>` already exists on `<server>`, and go back to step 3. The existing database is never dropped, renamed or overwritten, even when the owner asks for that in the same request; that is done by the owner, outside this checklist.
5. **Import**, run in the background (it outlives the default command timeout):

   ```powershell
   & "<SqlPackage.exe>" /a:Import /sf:"<file>.bacpac" /tdn:<name> /tsn:<server> /ttsc:True
   ```

   `/ttsc:True` trusts the local server's self-signed certificate; without it SqlPackage 161 and later refuses the connection. A row that names a SQL login instead of Windows authentication also names the environment variable that holds the password, passed as `/tu:<login> /tp:$env:<variable>`, never written out.
6. **Verify**: the command ended with `Successfully imported database`, and `SELECT state_desc FROM sys.databases WHERE name = N'<name>'` returns `ONLINE`. Report the database name, the server, the time the import took and the number of user tables (`SELECT COUNT(*) FROM [<name>].sys.tables WHERE is_ms_shipped = 0`).

When the import fails, report SqlPackage's error text. A failed import can leave a partial database under the new name: say so, and drop it only after the owner confirms, naming that database and nothing else.
