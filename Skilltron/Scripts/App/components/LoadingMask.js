Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.LoadingMask = React.createClass({
    propTypes: {
        text: React.PropTypes.string,
        shown: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            text: "",
            shown: false
        };
    },

    getInitialState: function () {
        return {
            toShow: this.props.shown,
            text: this.props.text || ""
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("loadmask:show", this.showMask, this);
        Skilltron.app.AppHelper.bind("loadmask:hide", this.hideMask, this);
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("loadmask:show", this.showMask, this);
        Skilltron.app.AppHelper.unbind("loadmask:hide", this.hideMask, this);
    },

    render: function () {
        return (
            <div className={"loading-mask-overlay " + (this.state.toShow ? "show" : "hide")}>
                <div className="loading-content">
                    <img className="disprz-loader" src={"Images/Loader.gif"} />
                    <div className="loading-mask-message">{this.state.text || S.getLocaleText("loadingMask.defaultLoadingMessage")}</div>
                </div>
            </div>);
    },

    showMask: function (config) {
        config = config || {};
        this.setState({
            toShow: true,
            text: config.text
        });
    },

    hideMask: function () {
        if (this.state.toShow === true) {
            this.setState({
                toShow: false,
                text: ""
            });
        }
    }
});



