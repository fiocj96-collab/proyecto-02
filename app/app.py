import streamlit as st
import pandas as pd
import pyodbc
from db import get_connection

st.set_page_config(page_title="PapeleríaClick - Catálogo y Gestión", layout="wide")
st.title("PapeleríaClick — Consulta de Catálogo y CRUD de Marcas")

def extraer_mensaje_sql(err: Exception) -> str:
    msg = str(err)
    if "[SQL Server]" in msg:
        return msg.split("[SQL Server]")[-1].strip()
    return msg

def ejecutar_consulta_sp(sql: str, params: tuple = ()) -> pd.DataFrame:
    with get_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(sql, params)
        if cursor.description is None:
            return pd.DataFrame()
        columnas = [col[0] for col in cursor.description]
        filas = [tuple(row) for row in cursor.fetchall()]
        return pd.DataFrame(filas, columns=columnas)

tab_catalogo, tab_crud = st.tabs(["1. Catálogo de Productos", "2. Mantenimiento de Marcas (CRUD)"])

# ==============================================================================
# PANTALLA 1: CATÁLOGO DE PRODUCTOS (SP: ConsultarCatalogo, ConsultarMarca, ConsultarCategoria)
# ==============================================================================
with tab_catalogo:
    st.subheader("Exploración del Catálogo")

    try:
        df_marcas_act = ejecutar_consulta_sp("EXEC dbo.ConsultarMarca @Activo = ?", (1,))
        df_cats_act = ejecutar_consulta_sp("EXEC dbo.ConsultarCategoria @Activo = ?", (1,))
    except Exception as e:
        st.error(f"Error al cargar filtros: {extraer_mensaje_sql(e)}")
        st.stop()

    col1, col2, col3, col4, col5 = st.columns([2.5, 2, 2, 1.5, 1.5])
    with col1:
        filtro_nombre = st.text_input("Buscar por nombre", placeholder="Ej. Producto, Cuaderno...")
    with col2:
        opciones_marca = {"Todas": None}
        for _, r in df_marcas_act.iterrows():
            opciones_marca[f"{r['Nombre']} (ID {r['IdMarca']})"] = int(r["IdMarca"])
        marca_sel = st.selectbox("Marca", list(opciones_marca.keys()))
    with col3:
        opciones_cat = {"Todas": None}
        for _, r in df_cats_act.iterrows():
            opciones_cat[f"{r['Nombre']} (ID {r['IdCategoria']})"] = int(r["IdCategoria"])
        cat_sel = st.selectbox("Categoría", list(opciones_cat.keys()))
    with col4:
        usar_precio = st.checkbox("Filtrar precio máx.")
        precio_max = st.number_input("Precio máximo (₡)", min_value=0.0, value=15000.0, step=500.0, disabled=not usar_precio)
    with col5:
        disp_opcion = st.selectbox("Disponibilidad", ["Todos", "Solo con stock", "Agotados"])

    param_nombre = filtro_nombre.strip() if filtro_nombre.strip() else None
    param_marca = opciones_marca[marca_sel]
    param_cat = opciones_cat[cat_sel]
    param_precio = float(precio_max) if usar_precio else None
    param_disp = None if disp_opcion == "Todos" else (1 if disp_opcion == "Solo con stock" else 0)

    try:
        df_catalogo = ejecutar_consulta_sp(
            "EXEC dbo.ConsultarCatalogo @Nombre = ?, @IdMarca = ?, @IdCategoria = ?, @PrecioMaximo = ?, @Disponible = ?",
            (param_nombre, param_marca, param_cat, param_precio, param_disp),
        )
        st.caption(f"Mostrando {len(df_catalogo)} producto(s) activo(s) mediante `dbo.ConsultarCatalogo`.")
        st.dataframe(df_catalogo, use_container_width=True, hide_index=True)

        if not df_catalogo.empty:
            st.markdown("#### Ver detalle e imágenes de producto (`dbo.ConsultarDetalleProducto`)")
            prod_ids = df_catalogo["IdProducto"].tolist()
            id_det = st.selectbox("Seleccione IdProducto para ver detalle", prod_ids)
            if st.button("Consultar detalle"):
                with get_connection() as conn:
                    cur = conn.cursor()
                    cur.execute("EXEC dbo.ConsultarDetalleProducto @IdProducto = ?", (int(id_det),))
                    cols1 = [c[0] for c in cur.description]
                    det_df = pd.DataFrame([tuple(r) for r in cur.fetchall()], columns=cols1)
                    st.dataframe(det_df, use_container_width=True, hide_index=True)

                    if cur.nextset() and cur.description:
                        cols2 = [c[0] for c in cur.description]
                        img_df = pd.DataFrame([tuple(r) for r in cur.fetchall()], columns=cols2)
                        if not img_df.empty:
                            st.write("Imágenes registradas:")
                            st.dataframe(img_df, use_container_width=True, hide_index=True)
                        else:
                            st.info("Este producto no tiene imágenes registradas.")
    except Exception as e:
        st.error(f"Error al consultar el catálogo: {extraer_mensaje_sql(e)}")

# ==============================================================================
# PANTALLA 2: CRUD DE UNA SOLA TABLA -> MARCA
# SPs: ConsultarMarca, InsertarMarca, ActualizarMarca, DesactivarMarca
# ==============================================================================
with tab_crud:
    st.subheader("Gestión de Marcas (`Marca`)")

    col_f1, col_f2 = st.columns([2, 1])
    with col_f1:
        busq_marca = st.text_input("Filtrar marca por nombre", key="crud_busq_marca")
    with col_f2:
        estado_marca = st.selectbox("Estado", ["Todos", "Activos", "Inactivos"], key="crud_estado_marca")

    p_nombre_m = busq_marca.strip() if busq_marca.strip() else None
    p_activo_m = None if estado_marca == "Todos" else (1 if estado_marca == "Activos" else 0)

    try:
        df_marcas = ejecutar_consulta_sp(
            "EXEC dbo.ConsultarMarca @IdMarca = ?, @Nombre = ?, @Activo = ?",
            (None, p_nombre_m, p_activo_m),
        )
        st.dataframe(df_marcas, use_container_width=True, hide_index=True)
    except Exception as e:
        st.error(f"Error al listar marcas: {extraer_mensaje_sql(e)}")
        df_marcas = pd.DataFrame()

    st.divider()
    c_crear, c_editar, c_baja = st.columns(3)

    # CREAR (InsertarMarca con OUTPUT)
    with c_crear:
        st.markdown("#### Crear Marca")
        with st.form("form_crear_marca"):
            nuevo_nombre = st.text_input("Nombre de la marca *")
            nueva_desc = st.text_area("Descripción", height=80)
            btn_crear = st.form_submit_button("Guardar marca")

            if btn_crear:
                if not nuevo_nombre.strip():
                    st.warning("El nombre de la marca es obligatorio.")
                else:
                    try:
                        with get_connection() as conn:
                            cur = conn.cursor()
                            sql_ins = """
                            DECLARE @IdNuevo INT;
                            EXEC dbo.InsertarMarca @Nombre = ?, @Descripcion = ?, @IdMarca = @IdNuevo OUTPUT;
                            SELECT @IdNuevo AS IdCreado;
                            """
                            cur.execute(
                                sql_ins,
                                (nuevo_nombre.strip(), nueva_desc.strip() if nueva_desc.strip() else None),
                            )
                            row = cur.fetchone()
                            id_creado = row[0] if row else None
                        st.success(f"Marca creada correctamente con ID: {id_creado}")
                        st.rerun()
                    except Exception as e:
                        st.error(f"Error de SQL Server: {extraer_mensaje_sql(e)}")

    # EDITAR (ActualizarMarca)
    with c_editar:
        st.markdown("#### Editar Marca")
        if not df_marcas.empty:
            ids_disp = df_marcas["IdMarca"].tolist()
            id_edit = st.selectbox("Seleccione IdMarca a editar", ids_disp, key="sel_edit_marca")
            fila_actual = df_marcas[df_marcas["IdMarca"] == id_edit].iloc[0]

            with st.form("form_editar_marca"):
                edit_nombre = st.text_input("Nombre *", value=str(fila_actual["Nombre"]))
                desc_val = "" if pd.isna(fila_actual["Descripcion"]) else str(fila_actual["Descripcion"])
                edit_desc = st.text_area("Descripción", value=desc_val, height=80)
                edit_activo = st.checkbox("Activo", value=bool(fila_actual["Activo"]))
                btn_editar = st.form_submit_button("Actualizar marca")

                if btn_editar:
                    if not edit_nombre.strip():
                        st.warning("El nombre no puede quedar vacío.")
                    else:
                        try:
                            with get_connection() as conn:
                                cur = conn.cursor()
                                cur.execute(
                                    "EXEC dbo.ActualizarMarca @IdMarca = ?, @Nombre = ?, @Descripcion = ?, @Activo = ?",
                                    (
                                        int(id_edit),
                                        edit_nombre.strip(),
                                        edit_desc.strip() if edit_desc.strip() else None,
                                        1 if edit_activo else 0,
                                    ),
                                )
                            st.success(f"Marca {id_edit} actualizada correctamente.")
                            st.rerun()
                        except Exception as e:
                            st.error(f"Error de SQL Server: {extraer_mensaje_sql(e)}")
        else:
            st.info("No hay marcas cargadas para editar.")

    # DESACTIVAR / BAJA LÓGICA (DesactivarMarca)
    with c_baja:
        st.markdown("#### Desactivar Marca (Baja lógica)")
        if not df_marcas.empty:
            ids_baja = df_marcas["IdMarca"].tolist()
            id_baja = st.selectbox("Seleccione IdMarca a desactivar", ids_baja, key="sel_baja_marca")
            st.caption("Ejecuta `dbo.DesactivarMarca` (`Activo = 0`) preservando el historial de productos y ventas.")
            if st.button("Desactivar marca", type="primary"):
                try:
                    with get_connection() as conn:
                        cur = conn.cursor()
                        cur.execute("EXEC dbo.DesactivarMarca @IdMarca = ?", (int(id_baja),))
                    st.success(f"Marca {id_baja} desactivada correctamente.")
                    st.rerun()
                except Exception as e:
                    st.error(f"Error de SQL Server: {extraer_mensaje_sql(e)}")
        else:
            st.info("No hay marcas disponibles.")