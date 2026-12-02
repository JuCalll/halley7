:- use_module(library(plunit)).
:- ensure_loaded(razonador).
:- consult(hechos_ejemplo).

% Uso: swipl -g run_tests -t halt pruebas.pl

hora_caso(H, M, S, T) :- T is 2254780800 + H * 3600 + M * 60 + S.

:- begin_tests(halley).

test(tarjeta_perdida_la_uso_irene) :-
    hora_caso(1, 39, 47, T), atom_number(A, T),
    responder([quien_tarjeta, 'LP-04', A], R),
    R.estado == identificada,
    R.candidatos = [C], C.persona == valcarcel.

test(irene_seguro_en_generadores) :-
    hora_caso(1, 38, 20, T), atom_number(A, T),
    responder([donde, valcarcel, A], R),
    R.estado == seguro, R.modulos == ['GEN'].

test(quien_en_generadores) :-
    hora_caso(1, 30, 0, T1), hora_caso(1, 38, 20, T2),
    atom_number(A1, T1), atom_number(A2, T2),
    responder([quien_en, 'GEN', A1, A2], R),
    findall(P-E, ( member(D, R.personas), P = D.persona, E = D.estado ), L),
    msort(L, [kimura-no, okafor-no, petrov-no, ruiz-si, valcarcel-si, vidal-no]).

test(recorrido_en_el_corte) :-
    hora_caso(1, 45, 0, T), atom_number(A, T),
    responder([recorrido, valcarcel, 'GEN', 'EXT', A, '5'], R),
    R.estado == si, R.ruta == ['GEN', 'ALM', 'EXT'].

% Antes del corte su tarjeta no abre P7, pero la tarjeta perdida LP-04 si: no se puede afirmar "no"
test(recorrido_sin_acceso_antes_del_corte_depende_de_la_tarjeta_perdida) :-
    hora_caso(1, 30, 0, T), atom_number(A, T),
    responder([recorrido, valcarcel, 'GEN', 'EXT', A, '5'], R),
    R.estado == posible, R.ruta == ['GEN', 'ALM', 'EXT'],
    memberchk(_{id: 'R74', nota: _}, R.evidencia).

% Vidal no abre P4 ni P5 (R29 lo confirma), pero LP-04 abre P5: posible en 6 minutos, no en 2
test(recorrido_con_tarjeta_perdida_respeta_el_tiempo) :-
    hora_caso(2, 40, 0, T), atom_number(A, T),
    responder([recorrido, vidal, 'DOR', 'GEN', A, '10'], R1),
    R1.estado == posible, R1.ruta == ['DOR', 'COM', 'RAD', 'GEN'],
    responder([recorrido, vidal, 'DOR', 'GEN', A, '2'], R2),
    R2.estado == no.

% A las 01:30 el sensor de ALM cuenta 0 y entre todos suman 6 de 6: nadie estaba en ALM ni afuera
test(sensor_del_mismo_instante_excluye) :-
    hora_caso(1, 30, 0, T), atom_number(A, T),
    responder([donde, vidal, A], R),
    \+ memberchk('ALM', R.modulos), \+ memberchk('EXT', R.modulos).

test(caida_de_temperatura_en_parte_del_intervalo) :-
    hora_caso(1, 52, 0, T1), hora_caso(1, 58, 0, T2),
    atom_number(A1, T1), atom_number(A2, T2),
    responder([exterior, A1, A2], R),
    R.estado == abierta_probable.

test(evidencia_sin_repetidos) :-
    responder([exterior, '0', '9999999999'], R),
    findall(Id, member(_{id: Id, nota: _}, R.evidencia), Ids),
    sort(Ids, Unicos), length(Ids, N), length(Unicos, N).

test(hora_de_otro_dia_lleva_fecha) :-
    hora(2254651200, H), H == "12/06 12:00:00",
    hora(2254786787, H2), H2 == "01:39:47".

test(puerta_exterior_abierta) :-
    responder([exterior, '0', '9999999999'], R),
    R.estado == abierta_probable,
    length(R.aperturas, 2).

test(persona_desconocida_no_es_falso) :-
    responder([donde, pepito, '2254786787'], R),
    R.estado == no_se_puede_saber.

test(pregunta_desconocida_siempre_responde) :-
    responder([adivina, algo], R),
    R.estado == no_reconocida.

test(el_anillo_no_cuelga_la_busqueda, [fail]) :-
    alcanza(nadie, 'COM', 'LAB-A', 2254786200, 2254786700, _).

:- end_tests(halley).