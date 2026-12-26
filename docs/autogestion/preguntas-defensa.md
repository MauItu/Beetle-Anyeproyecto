# Preguntas y respuestas para sustentar el anteproyecto

Preparación para la revisión de la Coordinación de Prácticas y Konemprendimiento. Las respuestas están
escritas para decirse en voz alta: primero la idea, después el dato. Todas las cifras salen del
[anteproyecto](anteproyecto-autogestion.docx) o del [documento maestro](../doctor-jk-proyecto.md).

## Presentación en 30 segundos

> Cuando un servidor falla, una empresa pequeña muchas veces no tiene quién entienda qué pasó. Doctor
> J/K es un programa que se instala en el servidor, detecta la falla, investiga la causa con
> inteligencia artificial y entrega un informe en español que cualquiera puede leer. Ya tengo un
> prototipo que detecta todas las fallas que le provocamos, pero solo acierta la causa en 4 de cada 10.
> En la práctica quiero llevarlo a 8 de cada 10, dejarlo listo para instalar y comprobar que la gente
> entiende los informes.

## Cifras para tener a mano

| Dato | Valor |
|---|---|
| Pruebas hechas al prototipo | 42: 27 fallas provocadas y 15 situaciones normales |
| Fallas detectadas | 27 de 27 |
| Falsas alarmas | 0 de 15 |
| Causa correcta | 11 de 27 (41 %). Meta: al menos 22 de 27 (80 %) |
| Tiempo hasta el informe | Unos 2 minutos (mediana de 115 segundos) |
| Costo de inteligencia artificial por informe | Menos de un centavo de dólar |
| Duración de la práctica | 16 semanas: del 25 de enero al 15 de mayo de 2027 |
| Precio preliminar | 650.000 pesos al año, hasta 10 servidores |
| Encuesta | Entre 30 y 40 respuestas: 57 % no paga hoy por monitoreo; 66 % pagaría entre 1 y 7 dólares al mes por servidor |

## Sobre la modalidad

**1. ¿Beetle es una empresa?**
No. Es una idea de negocio con un prototipo que funciona. No tiene clientes, ingresos ni está
constituida. La práctica busca que la idea llegue a un producto que se pueda mostrar.

**2. Si el prototipo ya existe, ¿qué vas a hacer en la práctica?**
Lo que le falta para ser un producto. Hoy se equivoca en más de la mitad de las causas, solo lo hemos
instalado nosotros y nadie ajeno ha leído los informes. Los cuatro objetivos atacan eso. Lo ya hecho se
toma como punto de partida y se mide antes y después, así que la mejora se puede comprobar.

**3. ¿El proyecto es tuyo?**
El prototipo lo hicimos entre dos personas y tenemos un acuerdo sobre el proyecto. La práctica es
trabajo individual mío, y el documento separa lo que ya existía de lo que voy a hacer.

**4. ¿Es lo mismo que tu trabajo de grado?**
No. Son proyectos distintos, con otro problema, otro producto y otros entregables.

**5. ¿Dónde se ve la Ingeniería de Sistemas?**
En todo el proyecto: programación en Python, sistemas operativos, pruebas automatizadas, seguridad de
la información, empaquetado de software y evaluación de un sistema con inteligencia artificial. El
lineamiento pide un resultado verificable, y aquí cada objetivo tiene una medida.

## Sobre el problema y el mercado

**6. ¿Cómo sabes que el problema existe?**
Por dos vías. Una encuesta internacional a 2.575 profesionales reporta 41 minutos en promedio para
detectar una falla grave y 54 para resolverla. Y en nuestra encuesta exploratoria, el 57 % no paga por
ninguna herramienta de monitoreo: ahí hay un espacio sin atender. La nuestra es pequeña y se difundió en foros: sirve para orientar, no
para demostrar. Por eso la repito en español y dirigida a Colombia.

**7. ¿Por qué no usar Datadog u otra herramienta que ya existe?**
Son buenas y también investigan con inteligencia artificial. Pero Datadog trabaja sobre su propia
plataforma, que hay que contratar y configurar, y HolmesGPT necesita fuentes de datos ya montadas.
Doctor J/K es para quien no tiene nada de eso: se instala en el servidor y explica en español.

**8. ¿De dónde sale el precio?**
De la encuesta. El plan de 650.000 pesos al año equivale a unos 1,7 dólares por servidor al mes si se
usan los 10, dentro del rango que aceptó el 66 %. Es preliminar: la práctica lo confirma o lo corrige
con la segunda encuesta, los precios de la competencia y el costo real.

**9. ¿Por qué no entrevistas empresas?**
Porque no quiero comprometer un resultado que depende de contactos que hoy no tengo. Uso fuentes que sí
puedo garantizar: dos encuestas, los precios publicados de la competencia y el costo medido. Sé que una
encuesta dice qué prefiere la gente, pero no por qué. Si Konemprendimiento me conecta con una empresa,
la entrevisto y lo sumo.

**10. ¿Cuánto vas a vender?**
La práctica no promete ventas. Mientras el diagnóstico se equivoque en más de la mitad de los casos, no
sería responsable venderlo. El resultado de negocio es el modelo: a quién, a qué precio, a qué costo y
cómo conseguir los primeros clientes.

**11. ¿Por qué lo pruebas en un servidor tuyo y no en una empresa?**
Porque un resultado de la práctica no puede depender de que una empresa acepte. Es una limitación y el
documento la reconoce. Si aparece una interesada, se suma con autorización escrita.

## Sobre la parte técnica

**12. ¿Por qué acierta solo el 41 %?**
Porque le faltan datos, más que inteligencia. De los 16 diagnósticos que fallaron o quedaron a medias,
en 12 el programa no recogió el dato clave. Por ejemplo, veía que la memoria se acababa, pero no qué
programa la consumía. Otros 3 tenían el dato y el modelo no lo usó, y 1 agregó una suposición.

**13. ¿Es realista llegar al 80 %?**
Sí, aunque es exigente. Si se corrigen esos 12 casos, serían 23 de 27, el 85 %. No está garantizado:
tener el dato no asegura que el modelo lo use bien. Si no llego, entrego la medición real y explico qué
faltó.

**14. ¿Cómo sé que no lo ajustaste solo para pasar tus propias pruebas?**
Agrego 3 fallas nuevas que no uso durante el ajuste y las reporto aparte. Si acierta en las conocidas y
falla en las nuevas, se va a notar.

**15. ¿No es solo ChatGPT con otro nombre?**
No. El modelo redacta el diagnóstico al final. Antes, el programa tiene que distinguir una falla real de
un pico normal, reunir los datos correctos y ocultar la información sensible. De hecho, la mayoría de
los errores actuales viene de los datos que recibe el modelo, no del modelo.

**16. ¿Y si la inteligencia artificial se equivoca y daña el servidor?**
En la práctica el agente solo informa; no modifica nada. La corrección automática existe en el
prototipo, pero queda apagada. Además, cada informe dice qué tan seguro está y qué causas descartó.

**17. ¿Qué pasa con los datos privados?**
Antes de enviar algo al modelo, el programa oculta direcciones, contraseñas y nombres de usuario. Ese
filtro no es perfecto y sus límites están documentados. Por eso el servidor de prueba no tendrá datos
personales de otras personas.

## Sobre la viabilidad

**18. ¿Alcanzas a hacer todo en 16 semanas?**
Sí, porque no empiezo de cero y porque recorté el alcance: no hay panel web, aplicación móvil, cobros ni
constitución de la empresa. Va del 25 de enero al 15 de mayo de 2027, las mismas fechas de clases del
calendario académico. En el receso, la semana 9, solo queda abierta la encuesta. La semana 8 es el punto
de control. Si me atraso, acorto la encuesta antes que las mediciones.

**19. ¿Cuánto cuesta hacerlo?**
Poco: un computador, un servidor virtual de bajo costo y el uso del modelo, que sale en menos de un
centavo de dólar por informe.

**20. ¿Qué entregas al final?**
La versión 1.0 con su informe de medición, el paquete con sus manuales, el informe de las 4 semanas de
operación, la prueba de comprensión y el modelo de negocio.

**21. ¿Qué pasa después de la práctica?**
Con un producto medido y un precio sustentado, el paso siguiente es probarlo con una primera empresa.
Ahí se decide si Beetle se constituye.

## Lo que conviene no afirmar

| Evita decir | Por qué | Di mejor |
|---|---|---|
| "Es el único que hace esto" | Datadog y HolmesGPT también investigan con inteligencia artificial | "Es para quien no tiene otra plataforma" |
| "Tiene 100 % de efectividad" | Eso es solo la detección; la causa correcta es 41 % | "Detecta todas las fallas provocadas y acierta la causa en 4 de cada 10" |
| "La encuesta demuestra que lo comprarían" | Es pequeña y sin muestreo | "La encuesta da un primer indicio" |
| "Los datos nunca salen del servidor" | Sí salen, filtrados, hacia el proveedor del modelo | "Se ocultan los datos sensibles antes de enviarlos" |
| Ventas, inversión o rentabilidad a 5 años | Fueron supuestos de un ejercicio de clase | "El modelo de negocio es un resultado de la práctica" |
