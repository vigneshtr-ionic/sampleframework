Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");
SkilltronUI.view.skilldetail.ClassroomBatchLocation = React.createClass({
    propTypes: {
        location: React.PropTypes.object.isRequired
    },

    componentDidMount: function () {
        var me = this;
        Skilltron.app.AppHelper.getGcpKeyAndLoadScript()
            .then(me.initiateMap)
            .catch((error) => console.warn("unable to load Google Maps", error))
    },

    initiateMap: function () {
        var latLng = new window.google.maps.LatLng(this.props.location.lat, this.props.location.lng);
        var mapProp = {
                center: latLng,
                zoom: 12,
                panControl: false,
                zoomControl: true,
                mapTypeControl: false,
                scaleControl: true,
                streetViewControl: false,
                overviewMapControl: true,
                rotateControl: false
            };
            var map = new window.google.maps.Map(this.refs.map, mapProp);
            var marker = new window.google.maps.Marker({
                position: latLng,
                title: this.props.location.locationName,
                map: map,
                draggable: false
        });
    
    },

    render: function () {
        return <div className={"location-detail"} ref={"map"}></div>;
    },
});