/// Palabra que el cliente escribe para confirmar; el servidor también la exige
/// (`DELETE /me` con `{"confirm": "ELIMINAR"}`).
const deleteAccountConfirmation = 'ELIMINAR';

/// Qué se borra y qué se conserva al eliminar la cuenta. Mismos textos que la web («Mi cuenta» y
/// `/eliminar-cuenta`).
const accountDeletionEffects = [
  'Se borran tus datos personales (nombre, teléfono, NIF), tus direcciones y tu carrito.',
  'Pierdes tus puntos de FORNEA CLUB y las recompensas que no hayas usado.',
  'Tus pedidos, tickets y facturas se conservan sin tus datos de contacto durante los plazos '
      'que exige la ley (las facturas, con los datos fiscales con que se emitieron).',
  'Tu correo queda libre: podrás crear una cuenta nueva con él, pero empezará de cero.',
];
