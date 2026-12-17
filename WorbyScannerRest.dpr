program WorbyScannerRest;

{$APPTYPE CONSOLE}

{$R *.res}

uses
  Horse,
 /// Horse.Paginate,
  DataSet.Serialize,
  System.SysUtils,
  unConfig in 'unConfig.pas',
  unDM in 'unDM.pas' {dm: TDataModule};

begin
  EnsureDefaultIni;
  THorse.Get('/ping',
    procedure(Req: THorseRequest; Res: THorseResponse)
    begin
      Res.Send('pong');
    end);

  THorse.Get('/login',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMLogin : TDM;
    begin
      DMLogin := TDM.Create(nil);

      if DMLogin.Login(req.query['user'], req.query['password'])then
        Res.Send(inttostr(DMLogin.usu_id))
      else
        Res.Send('Erro');

      Dmlogin.Free;
    end);

  THorse.Get('/impressora/zebra',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMConf: TDM;
      Erro: string;
      ListaJson: string;
    begin
      DMConf := TDM.Create(nil);
      Res.Send(DMConf.ImpressoraZebra.ToJSONArrayString());
      DMConf.Free;
    end);
  THorse.Get('/produtoslista',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMProdutos: TDM;
    begin
      DMProdutos := TDM.Create(nil);

      Res.Send(DMProdutos.ListaProdutosImpressao(req.query['desc'], req.query['codebar']).ToJSONArrayString());

      DMProdutos.Free;
    end);
  THorse.Get('/inventario',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMIventario : TDM;
    begin
      DMIventario := TDM.Create(nil);

      Res.Send(DMIventario.ListaItensInventario(req.query['dt_ini'], req.query['dt_fim'], req.query['desc'], req.query['codebar']).ToJSONArrayString());

      DMIventario.Free;
    end);

  THorse.Get('/produto',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMProduto : TDM;
    begin
      DMProduto := TDM.Create(nil);

      Res.Send(DMProduto.Produto(req.query['id']).ToJSONArrayString());

      DMProduto.Free;
    end);

  THorse.Get('/codigobarra',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DM : TDM;
    begin
      DM := TDM.Create(nil);

      Res.Send(DM.ProdutoCodeBar(req.query['codebar']).ToJSONArrayString());

      DM.Free;
    end);

  THorse.Get('/acertoestoque',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMAcerto : TDM;
    begin
      DMAcerto := TDM.Create(nil);

      if DMAcerto.AcertoEstoque(req.query['CodProd'], req.query['Usuario'], Strtofloat(req.query['QtdEstoque'])) then
        Res.Send('OK')
      else
        Res.Send('Erro ao efetuar o Acerto de Estoque!!!');

      DmAcerto.Free;
    end);

  THorse.Get('/ListaOrdemCompras',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMOrdemCompra : TDM;
    begin
      DMOrdemCompra := TDM.Create(nil);

      Res.Send(DMOrdemCompra.ListaOrdemCompra(req.query['dt_ini'], req.query['dt_fim'], req.query['nr_oc'], req.query['forn']).ToJSONArrayString());

      DMOrdemCompra.Free;
    end);
  THorse.Get('/alerta/estoque-minimo/lista',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMAlerta: TDM;
    begin
      DMAlerta := TDM.Create(nil);
      try
        Res.Send(DMAlerta.AlertaEstoqueMinimoLista.ToJSONArrayString());
      finally
        DMAlerta.Free;
      end;
    end);

  THorse.Get('/alerta/estoque-minimo',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMAlerta: TDM;
      msg: string;
    begin
      DMAlerta := TDM.Create(nil);
      try
        msg := DMAlerta.AlertaEstoqueMinimo;
        Res.ContentType('text/plain; charset=utf-8');
        if msg = '' then
          Res.Send('')
        else
          Res.Send(msg);
      finally
        DMAlerta.Free;
      end;
    end);

  THorse.Get('/etiqueta/imprimir',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMEtiqueta: TDM;
      Erro: string;
    begin
      DMEtiqueta := TDM.Create(nil);
      try
        if DMEtiqueta.ImprimirEtiqueta(
             Req.Query['cod_produto'],
             Req.Query['qtd'],
             Req.Query['impressora'],
             Erro) then
          Res.Send('OK')
        else
          Res.Status(400).Send(Erro);
      finally
        DMEtiqueta.Free;
      end;
    end);
  THorse.Post('/codigobarra/cadastrar',
    procedure(Req: THorseRequest; Res: THorseResponse)
    var
      DMCod: TDM;
      Erro: string;
    begin
      DMCod := TDM.Create(nil);
      try
        if DMCod.CadastrarCodigoBarra(Req.Query['cod_produto'], Req.Query['cod_barras'], Erro) then
          Res.Send('OK')
        else
          Res.Status(400).Send(Erro);
      finally
        DMCod.Free;
      end;
    end);

  THorse.Listen(ReadServerPort);
end.




