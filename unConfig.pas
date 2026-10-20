unit unConfig;

interface

uses
  System.SysUtils,
  System.IniFiles,
  FireDAC.Comp.Client;

function GetIniFilePath: string;
procedure EnsureDefaultIni;
function ReadServerPort: Integer;
procedure ApplyDbConfig(AConnection: TFDConnection);

implementation

function GetIniFilePath: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'WorbyScannerRest.ini';
end;

procedure EnsureDefaultIni;
var
  Ini: TIniFile;
begin
  if FileExists(GetIniFilePath) then
    Exit;

  Ini := TIniFile.Create(GetIniFilePath);
  try
    Ini.WriteInteger('SERVER', 'Port', 9000);

    Ini.WriteString('DATABASE', 'DriverID', 'PG');
    Ini.WriteString('DATABASE', 'Server', '26.236.165.177');
    Ini.WriteString('DATABASE', 'Port', '5432');
    Ini.WriteString('DATABASE', 'Database', 'orbi');
    Ini.WriteString('DATABASE', 'User_Name', 'postgres');
    Ini.WriteString('DATABASE', 'Password', '123');
  finally
    Ini.Free;
  end;
end;

function ReadServerPort: Integer;
var
  Ini: TIniFile;
begin
  EnsureDefaultIni;
  Ini := TIniFile.Create(GetIniFilePath);
  try
    Result := Ini.ReadInteger('SERVER', 'Port', 9000);
  finally
    Ini.Free;
  end;
end;

procedure ApplyDbConfig(AConnection: TFDConnection);
var
  Ini: TIniFile;
begin
  EnsureDefaultIni;
  Ini := TIniFile.Create(GetIniFilePath);
  try
    AConnection.Connected := False;
    AConnection.Params.Clear;
    AConnection.Params.Add('DriverID=' + Ini.ReadString('DATABASE', 'DriverID', 'PG'));
    AConnection.Params.Add('Server=' + Ini.ReadString('DATABASE', 'Server', '26.236.165.177'));
    AConnection.Params.Add('Port=' + Ini.ReadString('DATABASE', 'Port', '5432'));
    AConnection.Params.Add('Database=' + Ini.ReadString('DATABASE', 'Database', 'orbi'));
    AConnection.Params.Add('User_Name=' + Ini.ReadString('DATABASE', 'User_Name', 'postgres'));
    AConnection.Params.Add('Password=' + Ini.ReadString('DATABASE', 'Password', '123'));
    AConnection.LoginPrompt := False;
  finally
    Ini.Free;
  end;
end;

end.
