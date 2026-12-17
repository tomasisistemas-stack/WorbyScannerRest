unit unDM;

interface

uses System.SysUtils, System.StrUtils, System.Classes, System.JSON, Winapi.Windows, Winapi.WinSpool, FireDAC.Stan.Intf, FireDAC.Stan.Option,
  FireDAC.Stan.Error, FireDAC.UI.Intf, FireDAC.Phys.Intf, FireDAC.Stan.Def,
  FireDAC.Stan.Pool, FireDAC.Stan.Async, FireDAC.Phys, FireDAC.ConsoleUI.Wait, Data.DB,
  FireDAC.Comp.Client, FireDAC.Stan.Param, FireDAC.DatS, FireDAC.DApt.Intf,
  FireDAC.DApt, FireDAC.Comp.DataSet, FireDAC.Phys.PG, FireDAC.Phys.PGDef,
  unConfig, FireDAC.VCLUI.Wait;

type
  Tdm = class(TDataModule)
    FDConnection: TFDConnection;
    qConsulta: TFDQuery;
    FDPhysPgDriverLink1: TFDPhysPgDriverLink;
  private


    { Private declarations }
  public
    { Public declarations }
    usu_id : integer;
    constructor Create(AOwner: TComponent); override;
    function Login(usuario, senha: string): boolean;
    function ListaItensInventario(dt_ini, dt_fim, desc, codebar : string): TDataSet;
    function ListaProdutosImpressao(desc, codebar : string): TDataSet;
    function Produto(id: string): TDataSet;
    function ProdutoCodeBar(Codigo: string): TDataSet;
    function AcertoEstoque(CodigoProduto, Usuario: string;
      QtdAcerto: Real): boolean;
    function ListaOrdemCompra(dt_ini, dt_fim, numOC, Forn: string): TDataSet;
    function ImpressoraZebra: TDataSet;
    function AlertaEstoqueMinimo: string;
    function AlertaEstoqueMinimoLista: TDataSet;
    function ImprimirEtiqueta(CodigoProduto, Quantidade, CaminhoImpressora: string; out Erro: string): Boolean;
    function CadastrarCodigoBarra(CodProduto, CodBarras: string; out Erro: string): Boolean;
  end;

var
  dm: Tdm;

implementation

function AnsiToAscii(const S: string): string;
begin
  Result := S;
end;
{%CLASSGROUP 'System.Classes.TPersistent'}

{$R *.dfm}

constructor TDM.Create(AOwner: TComponent);
begin
  inherited;
  ApplyDbConfig(FDConnection);
end;


function TDM.Login(usuario, senha : string):boolean;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.sql.clear;
  qConsulta.sql.text := 'select u.codusu, u.logusu, u.nome, r.funcionario, u.email as email_usuario, u.cod_empresa as empresa, u.cod_representante, e.nom_empresa, e.nom_fantasia, e.fone, e.email, e.tipo, u.nivel from tbusu u ' +
      'left join representante r on r.id=u.cod_representante ' +
      'left join empresa e on e.cod_empresa=u.cod_empresa ' +
      'where senusu=' + QuotedStr(senha) + ' and logusu = ' + QuotedStr(usuario);
   qConsulta.Open;

   if qConsulta.IsEmpty then
     usu_id := 0
   else
     usu_id := qConsulta.FieldByName('codusu').AsInteger;

   Result := not qConsulta.IsEmpty;
end;


function TDM.ListaProdutosImpressao(desc, codebar : string):TDataSet;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.SQL.Clear;
  qConsulta.SQL.Text := 'SELECT distinct a.COD_PRODUTO, a.NOM_PRODUTO, a.CODIGO_BARRA, a.qtd_estoque, a.qtd_reservado, a.qtd_estoque_min, a.qtd_estoque_max, S.IMAGEM_BD ' +
                        'FROM PRODUTO a ' +
                        'LEFT OUTER JOIN SUBCATEGORIA S ON S.ID = A.SUBCATEGORIA '+
                        'LEFT OUTER JOIN COD_BARRAS B ON B.COD_PRODUTO = A.COD_PRODUTO '+
                        'WHERE a.STATUS <> ''S'' ';

  if Trim(codebar) <> '' then
     qConsulta.sql.Add( ' and (a.codigo_barra = :codebar or b.cod_barras = :codebar)')
  else
    qConsulta.SQL.Add(' AND (A.NOM_PRODUTO LIKE ''%' + desc + '%'' ' +
                      '   or a.cod_produto = :id) ');

  qConsulta.SQL.Add('order by nom_produto');

  if Trim(codebar) <> '' then
    qConsulta.ParamByName('codebar').AsString := codebar
  else
  begin
    if StrToIntDef(desc, 0) <> 0 then
      qConsulta.ParamByName('id').AsInteger := StrToInt(desc)
    else
      qConsulta.ParamByName('id').AsInteger := 0;
  end;

  qConsulta.Open;
  Result := qConsulta;
end;
function TDM.ListaItensInventario(dt_ini, dt_fim, desc, codebar : string):TDataSet;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.sql.clear;
  qConsulta.sql.text := 'SELECT distinct a.COD_PRODUTO, a.NOM_PRODUTO, a.CODIGO_BARRA, coalesce(a.QTD_ESTOQUE, 0) as qtd_estoque, s.imagem_bd, '+
                        '(SELECT DISTINCT max(B.DATA_ACERTO) FROM ACERTO_ESTOQUE B WHERE B.DATA_ACERTO between :DT_INI and :DT_FIM AND B.COD_PRODUTO = A.COD_PRODUTO) AS DATA_ACERTO '+
                        'FROM PRODUTO a  '+
                        'LEFT OUTER JOIN COD_BARRAS B ON B.COD_PRODUTO = A.COD_PRODUTO '+
                        'LEFT OUTER JOIN SUBCATEGORIA S ON S.ID = A.SUBCATEGORIA '+
                        'where '+
                        ' A.STATUS <> ''S'' ';

   if trim(codebar) <> '' then
     qConsulta.sql.Add( ' and (a.codigo_barra = :codebar or b.cod_barras = :codebar)')
   else if StrToIntDef(desc, 0) <> 0 then
     qConsulta.sql.Add( ' AND (A.cod_produto = '+desc+') ')
   else
     qConsulta.sql.Add( ' AND (A.NOM_PRODUTO LIKE ''%'+desc+'%'' ) ');

   qConsulta.sql.Add('order by nom_produto');

   qConsulta.ParambyName('dt_ini').asdatetime := strtodate(dt_ini);
   qConsulta.ParambyName('dt_fim').asdatetime := strtodate(dt_fim);

   if trim(codebar) <> '' then
     qConsulta.ParambyName('codebar').asstring := codebar;

   qConsulta.Open;
   Result := qConsulta;
end;


function TDM.ImpressoraZebra:TDataSet;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.SQL.Clear;
  qConsulta.SQL.Text := 'SELECT CAMINHO_COD_BARRAS FROM CONFIGURACAO union SELECT CAMINHO_COD_BARRAS2 FROM CONFIGURACAO ';
  qConsulta.Open;

  Result := qConsulta;
end;

function TDM.ListaOrdemCompra(dt_ini, dt_fim, numOC, Forn : string):TDataSet;
var
  where: string;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.sql.clear;
  qConsulta.sql.text := 'SELECT a.NR_OC, f.COD_FORNECEDOR||''-''||f.RAZAO_SOCIAL as RAZAO_SOCIAL, a.DTA_DOCUMENTO, a.VL_TOTAL '+
                        'FROM OC1 a inner join fornecedor f on (f.COD_FORNECEDOR = a.COD_FORNECEDOR) ';

  where := ' WHERE 1 = 1 ';
  where := where + ' AND a.DTA_DOCUMENTO between '+quotedstr(dt_ini)+' and '+quotedstr(dt_fim);

  if numOC <> '' then
    where := where + ' AND a.NR_OC = ' + numOC;

  if Forn <> '' then
  begin
    where := where + ' AND F.RAZAO_SOCIAL LIKE ''%' + Forn + '%''';
  end;

  where := where + ' ORDER BY a.NR_OC DESC';

  qConsulta.SQL.Add(where);
  qConsulta.Open;
  Result := qConsulta;
end;

function TDM.Produto(id : string):TDataSet;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.sql.clear;
  qConsulta.sql.text := 'SELECT distinct a.COD_PRODUTO||'' - ''||a.NOM_PRODUTO as produto, cast(a.qtd_estoque as integer) as qtd_estoque, cast(a.qtd_reservado as integer) as qtd_reservado, cast(a.qtd_estoque_min as integer) as qtd_estoque_min, cast(a.qtd_estoque_max as integer) as qtd_estoque_max, a.cod_produto, a.NOM_PRODUTO, a.QTD_EMBALAGEM, A.UNIDADE, A.CODIGO_BARRA, s.imagem_bd ' +
                        'FROM PRODUTO a LEFT OUTER JOIN SUBCATEGORIA s ON s.ID = a.SUBCATEGORIA ' +
                        'where a.cod_produto =:id';
  qConsulta.ParambyName('id').asInteger := StrToInt(id);

  qConsulta.Open;
  Result := qConsulta;
end;

function TDM.ProdutoCodeBar(Codigo : string):TDataSet;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.sql.clear;
  qConsulta.sql.text := 'SELECT distinct a.cod_produto, a.nom_produto, a.qtd_embalagem, a.COD_PRODUTO||'' -''||a.NOM_PRODUTO as produto, cast(a.qtd_estoque as integer) as qtd_estoque, cast(a.qtd_reservado as integer) as qtd_reservado, cast(a.qtd_estoque_min as integer) as qtd_estoque_min, cast(a.qtd_estoque_max as integer) as qtd_estoque_max, a.preco_venda, a.unidade, a.codigo_barra, s.imagem_bd ' +
                        'FROM PRODUTO a LEFT OUTER join subcategoria s on s.id = a.subcategoria where a.CODIGO_BARRA = ' + quotedstr(Codigo) + ' OR ' +
                        'a.cod_produto in (SELECT b.COD_PRODUTO FROM COD_BARRAS b where b.COD_PRODUTO = a.COD_PRODUTO and b.COD_BARRAS = ' + quotedstr(Codigo) + ') ';
  if StrToIntDef(Codigo, 0) > 0 then
    qConsulta.SQL.Text := qConsulta.SQL.Text + ' OR a.cod_produto = ' + Codigo;

  qConsulta.Open;
  Result := qConsulta;
end;

function TDM.AcertoEstoque(CodigoProduto, Usuario : string; QtdAcerto : Real) : boolean;
var
  Operacao: Integer;
  QtdAjuste: Double;
  QtdEstoque: Double;
begin
  Result := False;
  QtdEstoque := QtdAcerto;

  // Mesma regra do Unacerto_estoque.pas:
  // operacao 0 = entrada, operacao 1 = saida; qtd_acerto sempre positiva.
  if QtdEstoque >= 0 then
  begin
    Operacao := 0;
    QtdAjuste := QtdEstoque;
  end
  else
  begin
    Operacao := 1;
    QtdAjuste := Abs(QtdEstoque);
  end;

  try
    FDConnection.Connected;
    if not FDConnection.InTransaction then
      FDConnection.StartTransaction;

    qConsulta.Close;
    qConsulta.SQL.Clear;
    qConsulta.SQL.Text :=
      'INSERT INTO ACERTO_ESTOQUE (COD_PRODUTO, QTD_ACERTO, QTD_ESTOQUE, OPERACAO, DATA_ACERTO, MOTIVO, USUARIO) ' +
      'VALUES (:COD_PRODUTO, :QTD_ACERTO, :QTD_ESTOQUE, :OPERACAO, :DATA_ACERTO, :MOTIVO, :USUARIO)';

    qConsulta.ParamByName('COD_PRODUTO').AsInteger := StrToInt(CodigoProduto);
    qConsulta.ParamByName('QTD_ACERTO').AsFloat := QtdAjuste;
    qConsulta.ParamByName('QTD_ESTOQUE').AsFloat := QtdEstoque;
    qConsulta.ParamByName('OPERACAO').AsInteger := Operacao;
    qConsulta.ParamByName('DATA_ACERTO').AsDateTime := Now;
    qConsulta.ParamByName('MOTIVO').AsString := 'INVENTARIO';
    qConsulta.ParamByName('USUARIO').AsInteger := StrToInt(Usuario);
    qConsulta.ExecSQL;

    FDConnection.Commit;
    Result := True;
  except
    if FDConnection.InTransaction then
      FDConnection.Rollback;
    Result := False;
  end;
 end;


function TDM.AlertaEstoqueMinimoLista: TDataSet;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.SQL.Clear;
  qConsulta.SQL.Text :=
    'SELECT DISTINCT P.COD_PRODUTO, P.NOM_PRODUTO, P.QTD_ESTOQUE, P.QTD_RESERVADO, P.QTD_ESTOQUE_MIN, S.IMAGEM_BD ' +
    'FROM PRODUTO P ' +
    'LEFT OUTER JOIN SUBCATEGORIA S ON S.ID = P.SUBCATEGORIA ' +
    'WHERE P.QTD_ESTOQUE_MIN > 0 ' +
    'AND P.QTD_ESTOQUE < P.QTD_ESTOQUE_MIN ' +
    'AND EXISTS (SELECT 1 FROM ACERTO_ESTOQUE A WHERE A.COD_PRODUTO = P.COD_PRODUTO ' +
    'AND EXTRACT(YEAR FROM A.DATA_ACERTO) = EXTRACT(YEAR FROM CURRENT_DATE)) ' +
    'ORDER BY 1';
  qConsulta.Open;
  Result := qConsulta;
end;

function TDM.AlertaEstoqueMinimo: string;
var
  linhas: TStringList;
  linha: string;
begin
  FDConnection.Connected;
  qConsulta.Close;
  qConsulta.SQL.Clear;
  qConsulta.SQL.Text :=
    'SELECT DISTINCT P.COD_PRODUTO, P.NOM_PRODUTO, P.QTD_ESTOQUE, P.QTD_RESERVADO, P.QTD_ESTOQUE_MIN, S.IMAGEM_BD ' +
    'FROM PRODUTO P ' +
    'LEFT OUTER JOIN SUBCATEGORIA S ON S.ID = P.SUBCATEGORIA ' +
    'WHERE P.QTD_ESTOQUE_MIN > 0 ' +
    'AND P.QTD_ESTOQUE < P.QTD_ESTOQUE_MIN ' +
    'AND EXISTS (SELECT 1 FROM ACERTO_ESTOQUE A WHERE A.COD_PRODUTO = P.COD_PRODUTO ' +
    'AND EXTRACT(YEAR FROM A.DATA_ACERTO) = EXTRACT(YEAR FROM CURRENT_DATE)) ' +
    'ORDER BY 1';
  qConsulta.Open;

  linhas := TStringList.Create;
  try
    while not qConsulta.Eof do
    begin
      linha := qConsulta.FieldByName('COD_PRODUTO').AsString + '-' +
        qConsulta.FieldByName('NOM_PRODUTO').AsString;
      linhas.Add(linha);
      linhas.Add('..(Est.: ' +
        FormatFloat('#,###,##0.00', qConsulta.FieldByName('QTD_ESTOQUE').AsFloat) +
        ' / Res.: ' +
        FormatFloat('#,###,##0.00', qConsulta.FieldByName('QTD_RESERVADO').AsFloat) +
        ' / Min.: ' +
        FormatFloat('#,###,##0.00', qConsulta.FieldByName('QTD_ESTOQUE_MIN').AsFloat) + ')');
      linhas.Add('');
      qConsulta.Next;
    end;

    if linhas.Count = 0 then
      Result := ''
    else
      Result := TrimRight(linhas.Text);
  finally
    linhas.Free;
  end;
end;
function TDM.ImprimirEtiqueta(CodigoProduto, Quantidade, CaminhoImpressora: string; out Erro: string): Boolean;
const
  colunas = 27;
var
  f: TextFile;
  qtd, i, tam_descricao, tipo: Integer;
  codigo, nome, qtdEmb, unidade, codigoBarra, mostrarEmb: string;
  descricao, descricao1, descricao2, descricao3: string;
  mostra_unidade, mostra_empresa: Boolean;
begin
  Result := False;
  Erro := '';

  if StrToIntDef(CodigoProduto, 0) <= 0 then
  begin
    Erro := 'Codigo de produto invalido';
    Exit;
  end;

  qtd := StrToIntDef(Quantidade, 0);
  if qtd <= 0 then
  begin
    Erro := 'Quantidade invalida';
    Exit;
  end;

  FDConnection.Connected;

  qConsulta.Close;
  qConsulta.SQL.Clear;
  qConsulta.SQL.Text :=
    'SELECT DISTINCT COD_PRODUTO, NOM_PRODUTO, QTD_EMBALAGEM, UNIDADE, CODIGO_BARRA, MOSTRAR_EMB_ETIQUETA ' +
    'FROM PRODUTO WHERE COD_PRODUTO = :COD';
  qConsulta.ParamByName('COD').AsInteger := StrToInt(CodigoProduto);
  qConsulta.Open;

  if qConsulta.IsEmpty then
  begin
    Erro := 'Produto nao encontrado';
    Exit;
  end;

  codigo := qConsulta.FieldByName('COD_PRODUTO').AsString;
  nome := qConsulta.FieldByName('NOM_PRODUTO').AsString;
  qtdEmb := qConsulta.FieldByName('QTD_EMBALAGEM').AsString;
  unidade := qConsulta.FieldByName('UNIDADE').AsString;
  codigoBarra := qConsulta.FieldByName('CODIGO_BARRA').AsString;
  mostrarEmb := qConsulta.FieldByName('MOSTRAR_EMB_ETIQUETA').AsString;

  if Trim(codigoBarra) = '' then
    codigoBarra := codigo;

  if Trim(CaminhoImpressora) = '' then
  begin
    qConsulta.Close;
    qConsulta.SQL.Clear;
    qConsulta.SQL.Text := 'SELECT CAMINHO_COD_BARRAS FROM CONFIGURACAO';
    qConsulta.Open;

    if qConsulta.IsEmpty then
    begin
      Erro := 'Nao foi possivel localizar CAMINHO_COD_BARRAS na configuracao';
      Exit;
    end;

    CaminhoImpressora := Trim(qConsulta.FieldByName('CAMINHO_COD_BARRAS').AsString);
  end;

  if Trim(CaminhoImpressora) = '' then
  begin
    Erro := 'Caminho da impressora nao informado';
    Exit;
  end;

  tipo := 0;
  mostra_unidade := SameText(Trim(mostrarEmb), 'S');
  mostra_empresa := True;
  //CaminhoImpressora := 'c:\temp\teste.txt';
  try
    AssignFile(f, CaminhoImpressora);
    Rewrite(f);
    try
      for i := 1 to qtd do
      begin
        Writeln(f, ' ');
        Writeln(f, 'O');
        Writeln(f, 'OD');
        Writeln(f, 'N');
        Writeln(f, 'D7');
        Writeln(f, 'S2');
        Writeln(f, 'ZT');
        Writeln(f, 'Q407,29');

        Writeln(f, 'q784');

        descricao := codigo + '-' + nome;
        descricao := stringreplace(descricao, '"', '',[rfreplaceall]);
        tam_descricao := Length(AnsiToAscii(descricao));

        if tam_descricao > colunas then
        begin
          descricao := Copy(descricao, 1, 100);
          descricao1 := Copy(descricao, 1, colunas);
          descricao1 := ReverseString(descricao1);
          descricao1 := Copy(descricao1, Pos(' ', descricao1) + 1, colunas);
          descricao1 := ReverseString(descricao1);

          descricao2 := Trim(Copy(descricao, Length(descricao1) + 2, 100));
          descricao2 := Copy(descricao2, 1, colunas);
          descricao2 := ReverseString(descricao2);
          descricao2 := Copy(descricao2, Pos(' ', descricao2) + 1, colunas);
          descricao2 := ReverseString(descricao2);

          descricao3 := Trim(Copy(descricao, (Length(descricao1) + Length(descricao2) + 2), 40));

          Writeln(f, 'A25,15,0,3,2,2,N,"' + AnsiToAscii(descricao1) + '"');
          Writeln(f, 'A25,65,0,3,2,2,N,"' + AnsiToAscii(descricao2) + '"');
          Writeln(f, 'A25,115,0,3,2,2,N,"' + AnsiToAscii(descricao3) + ' - ' + qtdEmb + '/' + unidade + '"');

          Writeln(f, 'B25,165,0,E30,4,8,150,B,"' + codigoBarra + '"');
          if mostra_empresa then
          begin
            case tipo of
              0:
                begin
                  Writeln(f, 'A25,350,0,4,1,1,R,"www.plasfan.ind.br"');
                  Writeln(f, 'A325,350,0,2,1,2,N,"(47)3346-2052"');
                end;
              1:
                begin
                  Writeln(f, 'A325,350,0,2,1,2,N,"(47)3346-2052"');
                  Writeln(f, 'A25,350,0,4,1,1,R,"www.m7expositores.com.br"');
                end;
            end;
          end;
        end
        else
        begin
          Writeln(f, 'A25,15,0,3,2,2,N,"' + AnsiToAscii(descricao) + '"');
          if mostra_unidade then
            Writeln(f, 'A25,65,0,3,2,2,N,"' + qtdEmb + '/' + unidade + '"');
          Writeln(f, 'B25,165,0,E30,4,8,150,B,"' + codigoBarra + '"');
          if mostra_empresa then
          begin
            case tipo of
              0:
                begin
                  Writeln(f, 'A25,350,0,4,1,1,R,"www.plasfan.ind.br"');
                  Writeln(f, 'A325,350,0,2,1,2,N,"(47)3346-2052"');
                end;
              1:
                begin
                  Writeln(f, 'A325,350,0,2,1,2,N,"(47)3346-2052"');
                  Writeln(f, 'A25,350,0,4,1,1,R,"www.m7expositores.com.br"');
                end;
            end;
          end;
        end;

        Writeln(f, 'P1');
      end;
    finally
      CloseFile(f);
    end;

    Sleep(2000);
  except
    on E: Exception do
    begin
      Erro := 'Falha ao enviar etiqueta para impressora: ' + E.Message;
      Exit;
    end;
  end;

  Result := True;
end;

function TDM.CadastrarCodigoBarra(CodProduto, CodBarras: string; out Erro: string): Boolean;
var
  Cod: Integer;
  Barras: string;
begin
  Result := False;
  Erro := '';

  Cod := StrToIntDef(Trim(CodProduto), 0);
  Barras := Trim(CodBarras);

  if Cod <= 0 then
  begin
    Erro := 'Codigo de produto invalido';
    Exit;
  end;

  if Barras = '' then
  begin
    Erro := 'Codigo de barras nao informado';
    Exit;
  end;

  // a coluna cod_barras e CHAR(23)
  if Length(Barras) > 23 then
  begin
    Erro := 'Codigo de barras excede 23 caracteres';
    Exit;
  end;

  FDConnection.Connected;

  // 1) o produto precisa existir
  qConsulta.Close;
  qConsulta.SQL.Text := 'SELECT 1 FROM PRODUTO WHERE COD_PRODUTO = :COD';
  qConsulta.ParamByName('COD').AsInteger := Cod;
  qConsulta.Open;
  if qConsulta.IsEmpty then
  begin
    Erro := 'Produto nao encontrado';
    Exit;
  end;

  // 2) o codigo de barras nao pode estar em outro produto
  qConsulta.Close;
  qConsulta.SQL.Text :=
    'SELECT cod_produto FROM cod_barras WHERE cod_barras = :B1 ' +
    'UNION ' +
    'SELECT cod_produto FROM PRODUTO WHERE codigo_barra = :B2';
  qConsulta.ParamByName('B1').AsString := Barras;
  qConsulta.ParamByName('B2').AsString := Barras;
  qConsulta.Open;
  if not qConsulta.IsEmpty then
  begin
    Erro := 'Codigo de barras ja cadastrado no produto ' + qConsulta.Fields[0].AsString;
    Exit;
  end;

  // 3) insere
  try
    if not FDConnection.InTransaction then
      FDConnection.StartTransaction;

    qConsulta.Close;
    qConsulta.SQL.Text :=
      'INSERT INTO cod_barras (cod_barras, cod_produto, data) ' +
      'VALUES (:BARRAS, :COD, CURRENT_DATE)';
    qConsulta.ParamByName('BARRAS').AsString := Barras;
    qConsulta.ParamByName('COD').AsInteger := Cod;
    qConsulta.ExecSQL;

    FDConnection.Commit;
    Result := True;
  except
    on E: Exception do
    begin
      if FDConnection.InTransaction then
        FDConnection.Rollback;
      Erro := 'Falha ao cadastrar codigo de barras: ' + E.Message;
    end;
  end;
end;

end.




