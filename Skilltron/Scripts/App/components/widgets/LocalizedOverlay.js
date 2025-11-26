Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

// NOTES on Usage:
// - The container element inside which this React component is rendered, SHOULD HAVE
//   CSS position attribute set to relative.
// - The child HTML content passed to this element should be a single node.
SkilltronUI.util.LocalizedOverlay = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    render: function () {
        return (
            <div className={"local-overlay center-message text-center {0}".format(this.props.ctrCls)}>
                {this.props.children}
            </div>
        );
    }
});

