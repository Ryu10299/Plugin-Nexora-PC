-- TIPO: ModuleScript | ONDE: ReplicatedStorage | NOME: TeleportConfig
-- As sete places precisam pertencer a MESMA experiencia.
return {
 Places = {
  [1] = 128376219359121,
  [2] = 89461016633602,
  [3] = 0, -- Preencha o PlaceId real.
  [4] = 0,
  [5] = 0,
  [6] = 0,
  [7] = 0,
 },
 -- Por padrao, usa o papel Mestre existente no pacote.
 -- ATENCAO: o pacote original permite escolher Mestre na primeira entrada.
 -- Para restringir de verdade, defina SomenteLista = true e preencha UserIds.
 SomenteLista = false,
 MestresAutorizados = { -- UserIds, NAO nomes nem PlaceIds.
  -- [123456789] = true,
 },
 ServidorReservado = true, -- Mantem o grupo no mesmo servidor de destino.
 Intervalo = 8,
}
