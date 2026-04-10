import GUI from 'lil-gui';

export function createGUI(params, onModeToggle) {
  const gui = new GUI({ title: 'Kerr Black Hole' });

  const bhFolder = gui.addFolder('Black Hole');
  bhFolder.add(params, 'spin', 0.0, 0.998, 0.001).name('Spin (a/M)');
  bhFolder.add(params, 'mass', 0.5, 5.0, 0.1).name('Mass');

  const diskFolder = gui.addFolder('Accretion Disk');
  diskFolder.add(params, 'temperature', 3000, 15000, 100).name('Temperature (K)');
  diskFolder.add(params, 'density', 0.5, 5.0, 0.1).name('Density');
  diskFolder.add(params, 'diskSpeed', 0.1, 3.0, 0.1).name('Rotation Speed');
  diskFolder.add(params, 'showDisk').name('Show Disk');

  const visualFolder = gui.addFolder('Visual Features');
  visualFolder.add(params, 'showPhotonRing').name('Photon Ring');
  visualFolder.add(params, 'showJets').name('Jets');
  visualFolder.add(params, 'showErgosphere').name('Ergosphere');

  const fieldFolder = gui.addFolder('Field View');
  fieldFolder.add(params, 'frameDragScale', 0, 10, 0.1).name('Frame Drag Scale');
  fieldFolder.add(params, 'showWireframe').name('Show Wireframe');
  fieldFolder.add(params, 'wireframeOpacity', 0, 1, 0.01).name('Wire Opacity');
  fieldFolder.add(params, 'showLabels').name('Show Labels');
  fieldFolder.add(params, 'showGeodesics').name('Show Geodesics');
  fieldFolder.add(params, 'embeddingDepth', 0.5, 3.0, 0.1).name('Embed Depth');

  const renderFolder = gui.addFolder('Rendering');
  renderFolder.add(params, 'quality', 0.25, 2.0, 0.25).name('Quality');
  renderFolder.add(params, 'bloom', 0.0, 2.0, 0.1).name('Bloom');

  const modeObj = { toggleMode: () => onModeToggle() };
  gui.add(modeObj, 'toggleMode').name('Toggle View (Tab)');

  gui._folders = { diskFolder, visualFolder, fieldFolder, renderFolder };
  updateFolderVisibility(gui, params.mode);
  return gui;
}

export function updateFolderVisibility(gui, mode) {
  const { diskFolder, visualFolder, fieldFolder } = gui._folders;
  if (mode === 'normal') {
    diskFolder.show();
    visualFolder.show();
    fieldFolder.hide();
  } else {
    diskFolder.hide();
    visualFolder.hide();
    fieldFolder.show();
  }
}
