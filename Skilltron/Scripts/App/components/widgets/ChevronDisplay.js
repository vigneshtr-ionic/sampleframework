Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ChevronDisplay = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        chevronBgCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            chevronBgCls: ""
        };
    },

    render: function () {
        return (
            <div className={"chevron-display " + this.props.ctrCls}>
                <svg className={"chevron-bg " + this.props.chevronBgCls}>
                    <linearGradient id="SVGID_1_" gradientUnits="userSpaceOnUse" x1="5" y1="60" x2="145" y2="60">
                        <stop  offset="0" style={{ stopColor : "#00B1BB"}}/>
                        <stop  offset="0.9748" style={{ stopColor : "#0092D3"}}/>
                        <stop  offset="1" style={{ stopColor : "#0092D3"}}/>
                    </linearGradient>
                    <polygon fill="url(#SVGID_1_)" points="32,5 5,59.8 32,115 145,115 145,5 "/>
                </svg>
                {this.props.children}
            </div>
        );
    }
});

