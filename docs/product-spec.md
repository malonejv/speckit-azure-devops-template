Quiero desarrollar una aplicación de consola en C# (.NET) para comparar carpetas y detectar archivos duplicados, orientada a rendimiento, escalabilidad y usabilidad desde terminal.

A continuación se describe una lista detallada de issues/tareas de desarrollo organizadas por módulos o épicas, disponibles para analisis y evolución.

---

## FUNCIONALIDADES REQUERIDAS

1. Comparación entre dos carpetas

Implementar comparación recursiva entre dos directorios.

Debe incluir:

- Indexación completa de archivos:
  - ruta relativa
  - tamaño
  - fecha de modificación
  - hash SHA-256
- Persistencia del índice (SQLite o archivo local) para permitir comparaciones rápidas futuras.
- Comparación incremental:
  - usar tamaño + fecha como filtro rápido
  - recalcular hash solo cuando cambien metadatos
- Detección de:
  - archivos nuevos
  - eliminados
  - modificados
  - renombrados
- Uso de hash para igualdad exacta.
- Motor eficiente para grandes volúmenes de archivos (procesamiento paralelo y lectura por streaming).

---

2. Resolución de conflictos

Cuando el mismo archivo exista en ambas carpetas con contenido diferente:

- Marcar como conflicto.
- Para archivos de texto o código:
  - generar diff
  - proponer merge automático
  - integrar resolución asistida por IA para sugerir versión final o fusionar cambios
- Permitir acciones manuales:
  - mantener versión carpeta 1
  - mantener versión carpeta 2
  - merge manual
  - aplicar regla masiva para mantener toda una carpeta/subárbol completo desde carpeta 1 o carpeta 2
- Marcar conflictos como:
  - auto-resueltos
  - requieren intervención del usuario

---

3. Detección de duplicados en la carpeta actual (incluyendo subcarpetas)

Debe incluir:

Duplicados exactos:

- agrupación por tamaño
- cálculo de hash SHA-256
- agrupación hash → lista de rutas

Duplicados similares (fuzzy matching):

- texto: distancia de Levenshtein o similitud basada en diff
- imágenes: hash perceptual (pHash, aHash, dHash)
- detección de archivos renombrados
- umbral configurable de similitud

- Generar índice persistente para búsquedas rápidas sin recalcular todo cada ejecución.

Permitir acciones:

- eliminar duplicados
- conservar uno
- mover a carpeta quarantine
- ignorar

---

4. Interfaz de consola (UI/UX en terminal)

La aplicación debe funcionar completamente en consola con navegación interactiva tipo TUI.

Modos de visualización:

Modo A: Vista comparativa

- pantalla dividida
- izquierda: carpeta 1
- derecha: carpeta 2
- mostrar archivos presentes en uno y no en otro
- marcar estados: igual, modificado, nuevo, eliminado, conflicto
- permitir visibilidad de archivos por estado por separado: iguales, modificados, nuevos, eliminados, conflicto.

Modo B: Navegación por archivo

- recorrer árbol archivo por archivo
- al posicionarse sobre un elemento:
  - indicar si está duplicado
  - mostrar ubicación(es) del duplicado
  - mostrar estado de comparación

---

5. Navegación en consola

Definir experiencia de usuario típica de aplicaciones CLI/TUI:

- navegación con teclado (flechas, enter, backspace)
- atajos de acción (copiar, borrar, resolver conflicto)
- paneles divididos
- colores para estados
- scroll
- filtros
- búsqueda
- confirmaciones antes de acciones destructivas

Proponer librerías recomendadas para .NET (por ejemplo Spectre.Console u otras).

---

6. Arquitectura técnica

Generar issues para:

- modelo de dominio
- servicios de indexación
- motor de comparación
- motor de detección de duplicados
- módulo fuzzy matching
- integración IA
- persistencia del índice
- capa de presentación de consola
- configuración y logging
- tests unitarios e integración
- rendimiento (paralelización, async/await, procesamiento por lotes)
- manejo de errores y resiliencia

---

Dudas:
Definir qué tratamiento dar a archivos grandes (definir que es grande a partir del rendimiento de este tipo de procesos).

---

Objetivo final:
Generar los issues organizados por épicas o módulos, listos para copiar directamente a un backlog de proyecto (GitHub/Jira/Azure DevOps).
