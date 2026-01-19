 
-- Madelaine Molina Quiñonez evaluacion formativa 1

SET SERVEROUTPUT ON;

VARIABLE b_fecha_proceso VARCHAR2(20);
EXEC :b_fecha_proceso := TO_CHAR(SYSDATE,'DD-MM-YYYY');

DECLARE
  v_id_emp          EMPLEADO.ID_EMP%TYPE;
  v_numrun_emp      EMPLEADO.NUMRUN_EMP%TYPE;
  v_dvrun_emp       EMPLEADO.DVRUN_EMP%TYPE;
  v_appat_emp       EMPLEADO.APPATERNO_EMP%TYPE;
  v_apmat_emp       EMPLEADO.APMATERNO_EMP%TYPE;
  v_pnombre_emp     EMPLEADO.PNOMBRE_EMP%TYPE;
  v_snombre_emp     EMPLEADO.SNOMBRE_EMP%TYPE;
  v_fecha_nac       EMPLEADO.FECHA_NAC%TYPE;
  v_fecha_cont      EMPLEADO.FECHA_CONTRATO%TYPE;
  v_sueldo_base     EMPLEADO.SUELDO_BASE%TYPE;
  v_estado_civil    ESTADO_CIVIL.NOMBRE_ESTADO_CIVIL%TYPE;

  v_nombre_empleado USUARIO_CLAVE.NOMBRE_EMPLEADO%TYPE;
  v_nombre_usuario  USUARIO_CLAVE.NOMBRE_USUARIO%TYPE;
  v_clave_usuario   USUARIO_CLAVE.CLAVE_USUARIO%TYPE;

  v_fecha_proc       DATE;
  v_anios_trab       NUMBER;
  v_run_str          VARCHAR2(20);
  v_tercer_run       CHAR(1);
  v_last_sueldo      NUMBER;
  v_len_pnom         NUMBER;
  v_pnom3            VARCHAR2(3);
  v_year_nac_mas2    NUMBER;
  v_ult3_sueldo_str  VARCHAR2(3);
  v_letras_ap        VARCHAR2(2);
  v_mmYYYY           VARCHAR2(6);

  v_total_empleados  NUMBER := 0;
  v_cont             NUMBER := 0;

  FUNCTION letras_apellido(p_estado VARCHAR2, p_apellido VARCHAR2) RETURN VARCHAR2 IS
    ap   VARCHAR2(100) := LOWER(NVL(p_apellido,''));
    n    NUMBER := LENGTH(ap);
    est  VARCHAR2(100) := UPPER(NVL(p_estado,''));
    l1   VARCHAR2(1);
    l2   VARCHAR2(1);
  BEGIN
    IF n = 0 THEN
      RETURN 'xx';
    END IF;

    IF est IN ('CASADO','ACUERDO DE UNION CIVIL') THEN
      RETURN SUBSTR(ap, 1, 2);

    ELSIF est IN ('DIVORCIADO','SOLTERO') THEN
      l1 := SUBSTR(ap, 1, 1);
      l2 := SUBSTR(ap, n, 1);
      RETURN l1 || l2;

    ELSIF est = 'VIUDO' THEN
      l1 := CASE WHEN n >= 3 THEN SUBSTR(ap, n-2, 1) ELSE SUBSTR(ap, 1, 1) END;
      l2 := CASE WHEN n >= 2 THEN SUBSTR(ap, n-1, 1) ELSE SUBSTR(ap, 1, 1) END;
      RETURN l1 || l2;

    ELSIF est = 'SEPARADO' THEN
      RETURN SUBSTR(ap, GREATEST(n-1,1), 2);

    ELSE
      RETURN SUBSTR(ap, 1, 2);
    END IF;
  END;

BEGIN
  v_fecha_proc := TO_DATE(:b_fecha_proceso,'DD-MM-YYYY');

  -- SQL 1: limpieza para permitir ejecutar el bloque repetidamente
  EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';

  -- SQL 2: total de filas esperadas para validar COMMIT/ROLLBACK
  SELECT COUNT(*)
    INTO v_total_empleados
    FROM EMPLEADO
   WHERE ID_EMP BETWEEN 100 AND 320;

  FOR r IN (
    SELECT e.ID_EMP, e.NUMRUN_EMP, e.DVRUN_EMP,
           e.APPATERNO_EMP, e.APMATERNO_EMP,
           e.PNOMBRE_EMP, e.SNOMBRE_EMP,
           e.FECHA_NAC, e.FECHA_CONTRATO,
           e.SUELDO_BASE,
           ec.NOMBRE_ESTADO_CIVIL
      FROM EMPLEADO e
      JOIN ESTADO_CIVIL ec
        ON ec.ID_ESTADO_CIVIL = e.ID_ESTADO_CIVIL
     WHERE e.ID_EMP BETWEEN 100 AND 320
     ORDER BY e.ID_EMP
  ) LOOP
    v_cont := v_cont + 1;

    v_id_emp       := r.ID_EMP;
    v_numrun_emp   := r.NUMRUN_EMP;
    v_dvrun_emp    := r.DVRUN_EMP;
    v_appat_emp    := r.APPATERNO_EMP;
    v_apmat_emp    := r.APMATERNO_EMP;
    v_pnombre_emp  := r.PNOMBRE_EMP;
    v_snombre_emp  := r.SNOMBRE_EMP;
    v_fecha_nac    := r.FECHA_NAC;
    v_fecha_cont   := r.FECHA_CONTRATO;
    v_sueldo_base  := r.SUELDO_BASE;
    v_estado_civil := r.NOMBRE_ESTADO_CIVIL;

    v_nombre_empleado :=
      TRIM(v_pnombre_emp || ' ' ||
           NVL(v_snombre_emp,'') || ' ' ||
           v_appat_emp || ' ' ||
           v_apmat_emp);

    -- PL/SQL 1: cálculo de años trabajados desde fecha contrato a fecha proceso
    v_anios_trab := GREATEST(TRUNC(MONTHS_BETWEEN(v_fecha_proc, v_fecha_cont) / 12), 0);

    v_pnom3       := UPPER(SUBSTR(v_pnombre_emp, 1, 3));
    v_len_pnom    := LENGTH(v_pnombre_emp);
    v_last_sueldo := MOD(ROUND(v_sueldo_base), 10);

    v_nombre_usuario :=
      LOWER(SUBSTR(v_estado_civil, 1, 1)) ||
      v_pnom3 ||
      TO_CHAR(v_len_pnom) ||
      '*' ||
      TO_CHAR(v_last_sueldo) ||
      v_dvrun_emp ||
      TO_CHAR(v_anios_trab) ||
      CASE WHEN v_anios_trab < 10 THEN 'X' ELSE '' END;

    v_run_str        := LPAD(TO_CHAR(v_numrun_emp), 8, '0');
    v_tercer_run     := SUBSTR(v_run_str, 3, 1);
    v_year_nac_mas2  := TO_NUMBER(TO_CHAR(v_fecha_nac, 'YYYY')) + 2;
    v_ult3_sueldo_str:= LPAD(TO_CHAR(MOD(ROUND(v_sueldo_base) - 1, 1000)), 3, '0');
    v_letras_ap      := letras_apellido(v_estado_civil, v_appat_emp);
    v_mmYYYY         := TO_CHAR(v_fecha_proc, 'MMYYYY');

    v_clave_usuario :=
      v_tercer_run ||
      TO_CHAR(v_year_nac_mas2) ||
      v_ult3_sueldo_str ||
      v_letras_ap ||
      TO_CHAR(v_id_emp) ||
      v_mmYYYY;

    -- SQL 3: inserción del resultado por empleado en USUARIO_CLAVE
    INSERT INTO USUARIO_CLAVE
      (ID_EMP, NUMRUN_EMP, DVRUN_EMP, NOMBRE_EMPLEADO, NOMBRE_USUARIO, CLAVE_USUARIO)
    VALUES
      (v_id_emp, v_numrun_emp, v_dvrun_emp, v_nombre_empleado, v_nombre_usuario, v_clave_usuario);
  END LOOP;

  -- PL/SQL 2: confirmación solo si se procesó el total esperado
  IF v_cont = v_total_empleados THEN
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('OK: ' || v_cont || ' filas procesadas.');
  ELSE
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || v_cont || ' de ' || v_total_empleados || ' filas. Se aplica ROLLBACK.');
  END IF;

EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END;
/

SELECT COUNT(*) AS total_generados
FROM USUARIO_CLAVE;

SELECT *
FROM USUARIO_CLAVE
ORDER BY ID_EMP;
