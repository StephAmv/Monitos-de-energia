% s0_normal.pl - Escenario: todo en orden
% Demuestra: condiciones normales, sin alarmas

:- use_module('../hechos').

cargar_datos :-
    % Tiempo actual (dentro de la ventana para tener acumulado)
    assertz(ahora(45400)),
    
    % Lecturas frescas de todos los medidores (segundo 45395)
    assertz(lectura(acometida, v, 127, 45395)),
    assertz(lectura(p1_general, v, 126.5, 45395)),
    assertz(lectura(p1_general, kw, 10, 45395)),
    assertz(lectura(p1_motores, v, 126, 45395)),
    assertz(lectura(p1_motores, kw, 0, 45395)),
    assertz(lectura(p1_alumbrado, v, 126, 45395)),
    assertz(lectura(p1_alumbrado, kw, 2, 45395)),
    assertz(lectura(p2_general, v, 127, 45395)),
    assertz(lectura(p2_general, kw, 8, 45395)),
    assertz(lectura(p2_compartido, v, 126.5, 45395)),
    assertz(lectura(p2_compartido, kw, 6, 45395)),
    assertz(lectura(p3_aulas, v, 127, 45395)),
    assertz(lectura(p3_aulas, kw, 7, 45395)),
    
    % Consultas exitosas con tiempos normales
    assertz(consulta(acometida, ok, 40, 45395)),
    assertz(consulta(p1_general, ok, 50, 45395)),
    assertz(consulta(p1_motores, ok, 45, 45395)),
    assertz(consulta(p1_alumbrado, ok, 55, 45395)),
    assertz(consulta(p2_general, ok, 35, 45395)),
    assertz(consulta(p2_compartido, ok, 40, 45395)),
    assertz(consulta(p3_aulas, ok, 60, 45395)),
    
    % Lecturas de kw de acometida cada 5s desde el inicio de la ventana (45000) hasta 45395
    % Ventana actual: 45000 - 45900
    forall(
        between(0, 79, N),
        (Seg is 45000 + N * 5, assertz(lectura(acometida, kw, 25, Seg)))
    ).
