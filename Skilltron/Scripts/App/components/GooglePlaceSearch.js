Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.GooglePlaceSearch = React.createClass({
    propTypes: {
        onPlaceSelection: React.PropTypes.func,
        currentPlace: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            onPlaceSelection: Utils.emptyFn,
            currentPlace: null
        }
    },

    getInitialState: function () {
        var isLocationNotSet = (this.props.currentPlace === null || Object.keys(this.props.currentPlace).length === 0);
        return {
            currentPlace: isLocationNotSet ? null : this.props.currentPlace,
            locationInput: this.props.currentPlace ? this.props.currentPlace.locationName : "",
            showMapElement: false,
            currentCenterLocation: null
        };
    },

    componentDidMount: function () {
        var me = this;
        Skilltron.app.AppHelper.getGcpKeyAndLoadScript()
            .then(me.initializeMap)
            .catch((error) => console.warn("unable to load Google Maps", error))
    },

    componentDidUnMount: function () {
        var input = this.refs.pacInput;
        var searchBox = new google.maps.places.SearchBox(input);
        searchBox.removeEventListener("places_changed");
    },

    render: function () {
        var mapHideCls = this.state.showMapElement ? "" : " hide";
        return <div className={"location-search-container half-width input-part"}>
            <div className={"input-label-item "}>
                {S.getLocaleText("skillDetailedView.creation.setLocation")}
            </div>
            <div className="location-search-box">
                <input
                    ref="pacInput"
                    className="location-search-text-box controls "
                    value={this.state.locationInput}
                    type="text"
                    onChange={this.setLocationInput}
                    placeholder={S.getLocaleText("skillDetailedView.creation.searchLocation")}
                />
                <AppButton buttonCls={"close-icon cta-button locate-me-btn"}
                           buttonLabel={S.getLocaleText("skillDetailedView.creation.locateme")}
                           buttonIconCls={"icon-location-outline"}
                           isNewIcon={true}
                           clickHandler={this.showCurrentLocationMap}/>
                <div className={"map-overlay {0}".format(mapHideCls)}>
                    <div className={"map-container"}>
                        <AppButton buttonCls={"close-icon cta-button"}
                                   buttonIconCls={"icon-wrong"}
                                   clickHandler={this.hideMap}/>
                        <div ref="mapElement" className={"map-element"}/>
                        <AppButton buttonCls={"confirm-location"} ref={"confirmbtn"}
                                   buttonLabel={S.getLocaleText("skillDetailedView.creation.confirmlocation")}
                                   clickHandler={this.confirmCurrentLocation}/>
                    </div>
            </div>
            </div>
        </div>
    },

    confirmCurrentLocation: function () {
        this.setState({
            locationInput: this.state.currentCenterLocation.locationName,
            currentPlace: this.state.currentCenterLocation
        }, function () {
            this.props.onPlaceSelection(this.state.currentCenterLocation);
            this.hideMap();
        });
    },

    hideMap: function () {
        this.setState({
            showMapElement: false
        });
    },

    showCurrentLocationMap: function () {
        if (navigator.geolocation) {
            var me = this;
            this.setState({
                showMapElement: true
            }, function () {            // https://developer.mozilla.org/en-US/docs/Web/API/Geolocation/getCurrentPosition
                navigator.geolocation.getCurrentPosition(function (position) {      // Success callback function
                    var currentPosition = {
                        lat: position.coords.latitude,
                        lng: position.coords.longitude,
                    };
                    if (me.state.currentPlace) {
                        currentPosition = {
                            lat: me.state.currentPlace.lat,
                            lng: me.state.currentPlace.lng
                        };
                    }

                    me.getLocationName(currentPosition);
                    var map = new google.maps.Map(me.refs.mapElement, {
                        center: currentPosition,
                        mapTypeControl: false,
                        zoom: 15,
                    });
                    var markerLocation = new google.maps.LatLng(currentPosition.lat, currentPosition.lng);
                    var marker = new google.maps.Marker({
                        map: map,
                        position: markerLocation
                    });

                    google.maps.event.addListener(map, 'dragend', function () {
                        var newCenter = map.getCenter();
                        var latLng = {
                            lat: newCenter.lat(),
                            lng: newCenter.lng()
                        };
                        map.setCenter(latLng);
                        var markerPosition = new google.maps.LatLng(newCenter.lat(), newCenter.lng());
                        marker.setPosition(markerPosition);
                        me.getLocationName(latLng);
                    });

                }, () => {    // Error callback function
                    this.setState({
                        showMapElement: false
                    })
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("skillDetailedView.creation.locationpermissiondisabled")
                    })
                });
            });
        } else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.creation.locationbrowsersupport")
            })
        }
    },

    getLocationName: function (latLng) {
        var me = this;
        var geocoder = new google.maps.Geocoder();
        geocoder.geocode({
            'location': latLng
        }, function (results, status) {
            if (status === 'OK') {
                if (results[0]) {
                    me.setState({
                        currentCenterLocation: {
                            locationName: results[0].formatted_address,
                            lat: latLng.lat,
                            lng: latLng.lng
                        }
                    });
                } else {
                    console.log('No results found');
                }
            } else {
                console.log('Geocoder failed due to: ' + status);
            }
        });
    },

    setLocationInput: function (e) {
        this.setState({
            locationInput: e.currentTarget.value
        }, function () {
            if (this.state.locationInput === "") {
                this.props.onPlaceSelection(null);
            }
        });
    },

    initializeMap: function () {
        var input = this.refs.pacInput;
        var searchBox = new google.maps.places.SearchBox(input);
        var me = this;
        searchBox.addListener("places_changed", function () {
            const places = searchBox.getPlaces();
            if (places.length === 0) {
                return;
            }
            var selectedLocation = places[0];
            var location = selectedLocation.geometry.location;
            var lat = location.lat();
            var lng = location.lng();
            var currentPlace = {
                locationName: input.value,
                lat: lat,
                lng: lng
            };
            me.setState({
                locationInput: input.value,
                currentPlace: currentPlace
            }, function () {
                me.props.onPlaceSelection(currentPlace)
            });
        });
    }
});