Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.SlickImage = React.createClass({
    propTypes: {
        imageUrl: React.PropTypes.string.isRequired,
        ctrCls: React.PropTypes.string,
        onClick: React.PropTypes.func,
        tooltipText: React.PropTypes.string,
        onError: React.PropTypes.func,
        style: React.PropTypes.object,
        onLoad: React.PropTypes.func,
        draggable: React.PropTypes.string,
        uniqueId: React.PropTypes.string,
        includeDocs: React.PropTypes.bool
    },

    imageLoadedTimeoutId: null,

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onClick: Utils.emptyFn,
            onError: Utils.emptyFn,
            style: {},
            draggable: "auto",
            uniqueId: "",
            includeDocs: false
        };
    },

    getInitialState: function () {
        return {
            loaded: false
        };
    },

    componentDidMount: function () {
        // var img = new window.Image();
        // img.onload = this.onImageLoad();
        // img.src = this.props.imageUrl;
    },

    componentWillUnmount: function () {
        if(this.imageLoadedTimeoutId){
            clearTimeout(this.imageLoadedTimeoutId);
        }
    },

    getFileExtensionFromUrl: function (url) {
        const pathname = new URL(url).pathname;
        const filename = pathname.split('/').pop();
        const ext = filename.includes('.') ? filename.split('.').pop() : '';
        return ext.toLowerCase();
    },

    render: function () {
        var cls = this.props.ctrCls + (this.state.loaded ? " slick-image-loaded" : "");
        let isDoc = false;
        if(this.props.includeDocs){
            const ext = this.getFileExtensionFromUrl(this.props.imageUrl);
            isDoc = Skilltron.model.FileProcessing.SupportedDocumentFileExtensions.includes(ext);
        }
        return isDoc ?
            <iframe src={this.props.imageUrl} className={"slick-iframe " + cls}></iframe>
            : <img title={this.props.tooltipText}
                    data-dz-unique-id={this.props.uniqueId ? `slick-image-1743686258085-${this.props.uniqueId}` : undefined}
                    onError={this.props.onError}
                    onLoad={this.onImageLoad}
                    src={this.props.imageUrl}
                    className={"slick-image " + cls}
                    onClick={this.props.onClick}
                    style={this.props.style}
                    draggable={this.props.draggable}/>;
    },

    onImageLoad: function () {
        var me = this;
        this.imageLoadedTimeoutId = setTimeout(function () {
            clearTimeout(me.imageLoadedTimeoutId);
            if(!me.state.loaded){
                var cb = me.props?.onLoad && (() => {
                    me.props?.onLoad && me.props.onLoad()
                });
                me.setState({loaded: true}, cb);
            }
        }, 500);
    }

});
