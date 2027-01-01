(function(exports){
  "use strict";

  var FP = exports.FP || (exports.FP = {});
  var Map = FP.map || (FP.map = {});
  var compose = Map.compose || (FP.map.compose = {});


  compose.select = function(settings) {
    // copy min/max zoom into Leaflet options
    Object.keys(settings.tileProviders).forEach(function(k) {
      var p = settings.tileProviders[k];
      p.options = p.options || {};
      p.options.minZoom = p.minzoom;
      p.options.maxZoom = p.maxzoom;
    });

    var __ = {};

    var intitle = paramByName('title'), intext = paramByName('text');
    var inlat = paramByName('lat'), inlon = paramByName('lon');
    var inzoom = paramByName('zoom'), inprovider = paramByName('provider');
    var has_center = false, center;
    var cook = document.cookie.split('; ');
    if (!inlat && !inlon) {
      for (var i in cook) {
        var cs = cook[i].split('=');
        if (cs[0] == 'center') {
          var vs = cs[1].split(':');
          settings.initialView[0][0] = vs[0];
          settings.initialView[0][1] = vs[1];
          settings.initialView[1] = vs[2];
          has_center = true;
          break;
        }
      }
    }
    if (!has_center) {
      if (inlat) settings.initialView[0][0] = inlat;
      if (inlon) settings.initialView[0][1] = inlon;
      if (inzoom) settings.initialView[1] = inzoom;
    }
    if (inprovider) {
      if (!FP.map.utils.isTemplateString(inprovider))
        console.log('Invalid tile provider passed in URL!');
      else {
        var found = false;
        for (var p in settings.tileProviders)
          if (inprovider == settings.tileProviders[p].template) {
            settings.defaultProvider = p;
            found = true;
            break;
          }
        if (!found) {
          var new_provider = {
            label: 'User-provided',
            template: inprovider,
          };
          settings.tileProviders['userdefined'] = new_provider;
          settings.defaultProvider = 'userdefined';
        }
      }
    }

    var tileProviders = settings.tileProviders,
        defaultProviderLabel = settings.defaultProvider,
        tileLayer,
        utmGridLayer,
        map,
        pageComposer,
        zoomControls,
        lastTemplate,
        templateSelector;

    // create map
    map = L.map(settings.selector,
      L.Util.extend(FP.map.options, {
        center: settings.initialView[0],
        zoom: settings.initialView[1]
      })
    );

    // turn on leaflet-hash
    new L.Hash(map);

    // cache some elements
    var atlasRows = document.getElementById('atlas_rows'),
        atlasCols = document.getElementById('atlas_cols'),
        atlasZoom = document.getElementById('atlas_zoom'),
        atlasWest = document.getElementById('atlas_west'),
        atlasSouth = document.getElementById('atlas_south'),
        atlasEast = document.getElementById('atlas_east'),
        atlasNorth = document.getElementById('atlas_north'),
        atlasProvider = document.getElementById('atlas_provider'),
        atlasPaperSize = document.getElementById('atlas_paper_size'),
        atlasOrientation = document.getElementById('atlas_orientation'),
        atlasTitle = document.getElementById('atlas_title'),
        atlasText = document.getElementById('atlas_text');

    if (intitle) atlasTitle.value = intitle;
    if (atlasTitle.value === "Untitled") atlasTitle.value = "";

    if (intext) atlasText.value = intext;

    // set tileLayer
    if (defaultProviderLabel == 'userdefined') {
      var opt = document.createElement('option');
      opt.value = tileProviders[defaultProviderLabel].template;
      opt.textContent = 'User-provided';
      atlasProvider.appendChild(opt);
    }
    validateTileLayer(tileProviders[defaultProviderLabel].template);
    atlasProvider.value = tileProviders[defaultProviderLabel].template;

    // scale tool
    L.control.scale().addTo(map);

    // Area selection tool
    pageComposer = L.pageComposer({width:200, height:300, maxRows: settings.maxRows, maxPages: settings.maxPages});
    pageComposer.addTo(map);

    // Form listeners
    pageComposer.on('change', function(e){
      var pages = pageComposer.getPages();
      var bds = pageComposer.getPinnedBounds();

      var center = map.getCenter();
      document.cookie = 'center=' + center.lat + ':' + center.lng + ':' +
                        map.getZoom() + ' ; max-age=2592000';

      atlasRows.value = pages.rows;
      atlasCols.value = pages.cols;
      atlasZoom.value = map.getZoom();
      atlasWest.value = bds.getWest();
      atlasSouth.value = bds.getSouth();
      atlasEast.value = bds.getEast();
      atlasNorth.value = bds.getNorth();
    });

    atlasOrientation.addEventListener('change', function(){
      pageComposer.setOrientation(this.value);
    });

    atlasPaperSize.addEventListener('change', function(){
      pageComposer.setPaperSize(this.value);
    });

    atlasProvider.addEventListener('change', function(){
      validateTileLayer(this.value);
    });
    /*
    atlasUTMGrid.on('change', function() {
      var utmGridTemplate = 'https://tile.stamen.com/utm/{z}/{x}/{y}.png';
      if (atlasUTMGrid.prop('checked')) {
        if (!utmGridLayer) {
          utmGridLayer = L.tileLayer(FP.map.utils.conformTemplate(utmGridTemplate), {})
        }
        map.addLayer(utmGridLayer);
      } else {
        map.removeLayer(utmGridLayer);
      }
    });
    */

    // sync up the fields
    map.fire("move");
    atlasOrientation.dispatchEvent(new Event('change'));
    atlasPaperSize.dispatchEvent(new Event('change'));
    atlasProvider.dispatchEvent(new Event('change'));

    function paramByName(name) {
      var match = RegExp('[?&]' + name + '=([^&]*)').exec(window.location.search);
      return match && decodeURIComponent(match[1].replace(/\+/g, ' '));
    }

    function validateTileLayer(template) {
      var provider = Object.keys(tileProviders).map(function(k) {
        return [k, tileProviders[k]];
      }).filter(function(x) {
        return x[1].template === template;
      })[0];

      if (provider) {
        return setTileLayer(provider[1].template, provider[1].options);
      } else {
        if (FP.map.utils.isTemplateString(template)) {
          return setTileLayer(template, {});
        }

        console.error('Not a valid template string.');
        if (lastTemplate && templateSelector) templateSelector.value = lastTemplate;
        return false;
      }
    }

    // Set the map tile layer
    function setTileLayer(template, options) {
      if (map.hasLayer(tileLayer)) map.removeLayer(tileLayer);
      lastTemplate = template;

      tileLayer = L.tileLayer(FP.map.utils.conformTemplate(template), options || {}).addTo(map);

      return true;
    }

    return __;
  };
})(this);
