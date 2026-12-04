Package.describe({
  name: 'retronator:pixelartacademy-pixelpad-pico8',
  version: '0.2.0',
  // Brief, one-line summary of the package.
  summary: '',
  // URL to the Git repository containing the source code for this package.
  git: '',
  // By default, Meteor will default to using README.md for documentation.
  // To avoid submitting documentation, set this field to null.
  documentation: 'README.md'
});

Package.onUse(function(api) {
  api.use('retronator:landsofillusions');
  api.use('retronator:pixelartacademy-pixelpad');
  api.use('retronator:pixelartacademy-pixelpad-instructions');
  api.use('retronator:pixelartacademy-practice');
  api.use('retronator:pixelartacademy-learnmode');

  api.export('PixelArtAcademy');

  api.addComponent('pico8');
  api.addUnstyledComponent('instructions..');
  api.addComponent('drawer..');
  api.addFile('drawer/previousvariantsinstruction');
});
