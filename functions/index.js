const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");

admin.initializeApp();

exports.notificarSismo = functions.database
  .ref("/usuarios/{uid}/dispositivos/{deviceId}/sismos/{sismoId}")
  .onCreate(async (snapshot, context) => {

    const sismo = snapshot.val();

    const {
      uid,
      deviceId,
      sismoId,
    } = context.params;

    console.log(
      `[Sismo] UID: ${uid} | Device: ${deviceId} | ID: ${sismoId}`
    );

    console.log(
      `[Sismo] Datos:`,
      JSON.stringify(sismo)
    );

    console.log(
      `[Sismo] confirmado:`,
      sismo?.confirmado,
      `| tipo:`,
      typeof sismo?.confirmado
    );

    // ─────────────────────────────────────────────
    // Validar sismo confirmado
    // ─────────────────────────────────────────────
    const confirmado =
      sismo?.confirmado === true ||
      sismo?.confirmado === "true";

    if (!sismo || !confirmado) {

      console.log(
        "[Sismo] No confirmado, ignorando."
      );

      return null;
    }

    // ─────────────────────────────────────────────
    // Obtener datos
    // ─────────────────────────────────────────────
    const magnitud =
      Number(sismo.magnitud_g ?? 0);

    const fecha =
      sismo.fecha ?? "Sin fecha";

    const deviceName =
      sismo.device_name ?? "Sensor";

    // ─────────────────────────────────────────────
    // Obtener token
    // ─────────────────────────────────────────────
    const tokenSnap = await admin
      .database()
      .ref(`/usuarios/${uid}/fcm_token`)
      .get();

    if (!tokenSnap.exists()) {

      console.log(
        "[FCM] Usuario sin token."
      );

      return null;
    }

    const token = tokenSnap.val();

    console.log(
      `[FCM] Token encontrado: ${token}`
    );

    // ─────────────────────────────────────────────
    // Construir mensaje
    // ─────────────────────────────────────────────
    const mensaje = {

      token: token,

      notification: {
        title: "¡Sismo detectado!",
        body:
          `${deviceName}: ` +
          `${magnitud.toFixed(3)} g`,
      },

      data: {
        uid: uid,
        deviceId: deviceId,
        sismoId: sismoId,
        magnitud: magnitud.toString(),
        fecha: fecha,
      },

      android: {
        priority: "high",

        notification: {
          channelId: "sismos",
          sound: "default",
          priority: "max",
        },
      },

      apns: {
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    };

    // ─────────────────────────────────────────────
    // Enviar notificación
    // ─────────────────────────────────────────────
    try {

      const response =
        await admin.messaging().send(
          mensaje
        );

      console.log(
        "[FCM] ✓ Enviado:",
        response
      );

      return null;

    } catch (error) {

      console.error(
        "[FCM] ✗ Error:",
        error
      );

      // ─────────────────────────────────────────
      // Token aún propagándose
      // NO borrar inmediatamente
      // ─────────────────────────────────────────
      if (
        error.code ===
        "messaging/registration-token-not-registered"
      ) {

        console.log(
          "[FCM] Token aún no propagado o inválido temporalmente."
        );

        return null;
      }

      return null;
    }
  });