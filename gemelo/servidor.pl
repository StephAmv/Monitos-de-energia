% servidor.pl - Servidor web del gemelo digital #8 Monitor de energia
% Autora: Stephanie Ariana Medrano Vargas (23212013)

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_files)).
:- use_module(hechos).
:- use_module(reglas).

:- initialization(main, main).

:- http_handler(root(.), inicio, []).
:- http_handler(root(api/escenarios), api_escenarios, []).
:- http_handler(root(api/escenario), api_cambiar_escenario, []).
:- http_handler(root(api/estado), api_estado, []).
:- http_handler(root(api/demanda), api_demanda, []).
:- http_handler(root(api/que_falta), api_que_falta, []).
:- http_handler(root(api/hipotesis), api_hipotesis, []).
:- http_handler(root(api/situaciones), api_situaciones, []).
:- http_handler(root(api/caida), api_caida, []).
:- http_handler(root(api/reparto), api_reparto, []).
:- http_handler(prefix(web), sirve_archivos, [prefix]).

main(Argv) :-
    (Argv = [A|_], atom_number(A, Puerto) -> true ; Puerto = 8080),
    servidor(Puerto),
    thread_get_message(_).

servidor(Puerto) :-
    cargar_escenario(s0_normal),
    http_server(http_dispatch, [port(Puerto)]),
    format("Gemelo digital en http://localhost:~w/~n", [Puerto]).

inicio(Peticion) :-
    http_reply_file('web/index.html', [], Peticion).

sirve_archivos(Peticion) :-
    http_reply_from_files('web/', [], Peticion).

% Helper: convierte un termino de Explicacion a lista de frases
explicacion_a_frases([], []).
explicacion_a_frases([T|Ts], [Frase|Fs]) :-
    termino_a_frase(T, Frase),
    explicacion_a_frases(Ts, Fs).

termino_a_frase(acumulado(K), Frase) :-
    format(atom(Frase), 'Acumulado: ~2f kW·s', [K]).
termino_a_frase(restante_s(S), Frase) :-
    format(atom(Frase), 'Tiempo restante: ~w s', [S]).
termino_a_frase(kw_actual(K), Frase) :-
    format(atom(Frase), 'Potencia actual: ~2f kW', [K]).
termino_a_frase(esperado_motores(K), Frase) :-
    format(atom(Frase), 'Contribución de motores: ~2f kW·s', [K]).
termino_a_frase(promedio_proyectado(P), Frase) :-
    format(atom(Frase), 'Proyectado: ~2f kW', [P]).
termino_a_frase(lecturas_faltantes(L), Frase) :-
    length(L, N),
    format(atom(Frase), 'Lecturas faltantes: ~w', [N]).
termino_a_frase(tipo(T), Frase) :-
    format(atom(Frase), 'Tipo de alarma: ~w', [T]).
termino_a_frase(limite(L), Frase) :-
    format(atom(Frase), 'Límite: ~2f kW', [L]).
termino_a_frase(T, Frase) :-
    format(atom(Frase), '~w', [T]).

% GET /api/escenarios
api_escenarios(_Peticion) :-
    catch(
        (escenario_actual(Actual),
         findall(_{nombre: N, descripcion: D},
                 descripcion_escenario(N, D),
                 Escenarios),
         reply_json_dict(_{actual: Actual, escenarios: Escenarios})),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).

% GET /api/escenario?nombre=X
api_cambiar_escenario(Peticion) :-
    catch(
        (http_parameters(Peticion, [nombre(Nombre, [])]),
         cargar_escenario(Nombre),
         reply_json_dict(_{actual: Nombre, ok: true})),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).

% GET /api/estado
api_estado(_Peticion) :-
    catch(
        (ahora(Ahora),
         findall(_{id: M, piso: P, bus: B, turno: O,
                   ultimo_ms: Ms, edad_s: Edad, v: V, kw: Kw,
                   estado: Est, rol: Rol},
                 (medidor(M, P, B, O),
                  (findall(S-MsC, consulta(M, _, MsC, S), Cs),
                   sort(Cs, CsOrd),
                   (CsOrd = [] -> Ms = null ; reverse(CsOrd, [_-Ms|_]))),
                  (edad(M, E) -> Edad = E ; Edad = null),
                  (valor(M, v, conocido(VVal)) -> V = VVal ; V = null),
                  (valor(M, kw, conocido(KVal)) -> Kw = KVal ; Kw = null),
                  (fresca(M, kw, si) -> Est = fresco ;
                   fresca(M, kw, no) -> Est = viejo ;
                   fresca(M, kw, no_se) -> Est = sin_dato ;
                   Est = sin_dato),
                  (aislar(M, _) -> Rol = causante ;
                   victima(M, _) -> Rol = victima ;
                   Rol = normal)),
                 Medidores),
         findall(_{piso: Piso, kw: KwP, estado: EstP, detalle: Det},
                 (member(Piso, [piso1, piso2, piso3]),
                  (medidor(MGen, Piso, _, _),
                   atom_concat(_, '_general', MGen),
                   valor(MGen, kw, conocido(KwP)) -> true ; KwP = null),
                  (catch(causa_caida(Piso, Causa, _, _, _), _, fail),
                   Causa \= sin_caida ->
                      EstP = Causa,
                      format(atom(Det), 'Caída: ~w', [Causa])
                  ;  EstP = normal,
                     Det = 'Normal')),
                 Pisos),
         reply_json_dict(_{ahora: Ahora, medidores: Medidores, pisos: Pisos})),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).

% GET /api/demanda
api_demanda(_Peticion) :-
    catch(
        (ahora(Ahora),
         ventana_actual(Inicio, Fin),
         limite(ventana_s, Duracion),
         Transcurrido is Ahora - Inicio,
         Progreso is Transcurrido / Duracion,
         Restante is Fin - Ahora,
         acumulado_ventana(AcumKws, Faltantes),
         AcumKw is AcumKws / Duracion,
         proyeccion([], ProyKw, _, Expl),
         alarma_demanda(Tipo, MargenKw, Certeza, _),
         limite(demanda, LimiteKw),
         explicacion_a_frases(Expl, Frases),
         (diferir(Motor, Hasta, Falla) ->
             proyeccion([Motor], ProySinMotor, _, _),
             Rec = _{motor: Motor, hasta: Hasta, se_le_falla_a: Falla, proyectado_kw: ProySinMotor}
         ;   Rec = null),
         reply_json_dict(_{inicio: Inicio, fin: Fin, ahora: Ahora,
                          progreso: Progreso, restante_s: Restante,
                          acumulado_kws: AcumKws, acumulado_kw: AcumKw,
                          proyectado_kw: ProyKw, limite_kw: LimiteKw,
                          margen_kw: MargenKw, alarma: Tipo, certeza: Certeza,
                          faltantes: Faltantes, recomendacion: Rec,
                          explicacion: Frases})),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).

% GET /api/que_falta?entidad=X
api_que_falta(Peticion) :-
    catch(
        (http_parameters(Peticion, [entidad(EntStr, [])]),
         atom_string(Ent, EntStr),
         (catch(que_falta(Ent, Cambios), _, fail) -> 
             format(atom(CambiosStr), '~w', [Cambios]),
             CambiosResp = CambiosStr
         ;   CambiosResp = 'ninguno'),
         reply_json_dict(_{entidad: Ent, cambios: CambiosResp})),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).

% GET /api/hipotesis?motor=X&retraso=Y
api_hipotesis(Peticion) :-
    http_parameters(Peticion, [motor(MotorStr, []), retraso(RetrasoStr, [])]),
    atom_string(Motor, MotorStr),
    atom_number(RetrasoStr, Retraso),
    catch(
        ((alarma_demanda(TipoAntes, _, _, _) -> true ; TipoAntes = ninguna),
         (proyeccion([], ProyAntes, _, _) -> true ; ProyAntes = 0),
         (hipotesis(mover(Motor, Retraso), ventana, Decision, _) ->
             (Decision = alarma(TipoDespues, _, _, _) ->
                 (proyeccion([], ProyDespues, _, _) -> true ; ProyDespues = 0),
                 Frases = ['Hipótesis ejecutada con motor']
             ;   TipoDespues = ninguna,
                 ProyDespues = ProyAntes,
                 Frases = ['Hipótesis ejecutada'])
         ;   TipoDespues = TipoAntes,
             ProyDespues = ProyAntes,
             Frases = ['Motor sin arranque previsto en este escenario']),
         reply_json_dict(_{antes: _{alarma: TipoAntes, proyectado_kw: ProyAntes},
                          despues: _{alarma: TipoDespues, proyectado_kw: ProyDespues},
                          explicacion: Frases})),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).

% GET /api/situaciones
api_situaciones(_Peticion) :-
    catch(
        (findall(E-S,
                 (medidor(E, _, _, _),
                  member(S, [medidor_lento, lectura_atrasada]),
                  catch(situacion(E, S, _), _, fail)),
                 Pares),
         maplist([E-S, _{entidad: E, situacion: S, evidencia: 'Detectado', certeza: firme}]>>true, 
                 Pares, Situaciones),
         reply_json_dict(_{situaciones: Situaciones})),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).

% GET /api/caida?piso=X
api_caida(Peticion) :-
    http_parameters(Peticion, [piso(PisoStr, [])]),
    atom_string(Piso, PisoStr),
    (member(Piso, [piso1, piso2, piso3]) -> true ; Piso = piso1),
    (catch(causa_caida(Piso, Causa, EvTerm, DescTerm, DatoTerm), _, fail) ->
        format(atom(EvStr), '~w', [EvTerm]), EvFrases = [EvStr],
        (DescTerm = ninguna -> DescFrases = [] ; 
         format(atom(DescStr), '~w', [DescTerm]), DescFrases = [DescStr]),
        (DatoTerm = ninguno -> DatoFrases = [] ;
         format(atom(DatoStr), '~w', [DatoTerm]), DatoFrases = [DatoStr])
    ;   Causa = sin_caida,
        EvFrases = [],
        DescFrases = [],
        DatoFrases = []
    ),
    reply_json_dict(_{causa: Causa, evidencia: EvFrases,
                     descartada: DescFrases, dato_que_falta: DatoFrases}).

% GET /api/reparto
api_reparto(_Peticion) :-
    catch(
        ((catch((reparto_energia(Lab, Ofi, Regla, Certeza),
                 reparto_demanda(LabD, OfiD, PctLab, PctOfi, VentanaSeg)), _, fail)) ->
             limite(fp_minimo, FpMin),
             (catch(factor_potencia(p2_compartido, VentanaSeg, Fp, Penaliza), _, fail) ->
                 (Penaliza == si -> PenBool = true ; PenBool = false),
                 format(atom(FpTexto), 'FP: ~2f (mínimo ~2f)', [Fp, FpMin])
             ;   Fp = null, PenBool = false, FpTexto = 'Sin datos'),
             (catch(consumo_nocturno(laboratorio, EstNoc, ExplNoc), _, fail) ->
                 format(atom(NocStr), '~w', [ExplNoc]),
                 NocFrases = [NocStr]
             ;   EstNoc = no_se, NocFrases = []),
             findall(Q, se_le_falla_a(_, Q), FallasRaw),
             maplist([F, Texto]>>format(atom(Texto), '~w', [F]), FallasRaw, Fallas),
             Nota = 'Reparto según política definida',
             reply_json_dict(_{regla: Regla, certeza: Certeza,
                              energia: _{lab: Lab, ofi: Ofi},
                              demanda: _{lab: LabD, ofi: OfiD, pct_lab: PctLab,
                                         pct_ofi: PctOfi, ventana: VentanaSeg},
                              nota: Nota,
                              fp: _{valor: Fp, minimo: FpMin, penaliza: PenBool, texto: FpTexto},
                              nocturno: _{estado: EstNoc, explicacion: NocFrases},
                              se_le_falla_a: Fallas})
        ;   Nota = 'No hay datos de reparto en este escenario',
            reply_json_dict(_{regla: Nota, certeza: no_aplica,
                             energia: _{lab: 0, ofi: 0},
                             demanda: _{lab: 0, ofi: 0, pct_lab: 0, pct_ofi: 0, ventana: 0},
                             nota: Nota,
                             fp: _{valor: null, minimo: 0.9, penaliza: false, texto: 'Sin datos'},
                             nocturno: _{estado: no_se, explicacion: []},
                             se_le_falla_a: []})
        ),
        Error,
        (format(atom(Msg), '~w', [Error]),
         reply_json_dict(_{error: Msg}, [status(500)]))
    ).
