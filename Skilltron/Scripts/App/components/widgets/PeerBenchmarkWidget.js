Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.PeerBenchmarkWidget = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        peersAheadCount: React.PropTypes.number,
        peersCount: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    render: function () {

        var benchmarkText, iconClassName, clsColor;
        var rank = (this.props.peersAheadCount + 1) / (this.props.peersCount + 1); /// adding 1 to peersCount as the data excludes the current learner

        if (rank <= 0.25) {  // first quartile - plane
            benchmarkText = S.getLocaleText("widgets.peerBenchmarkWidget.earlyFinisher");
            iconClassName = "icon-airplane";
            clsColor = "ahead-icon";
        } else if (rank <= 0.5) {  // second quartile - horse
            benchmarkText = S.getLocaleText("widgets.peerBenchmarkWidget.topHalfFinisher");
            iconClassName = "icon-horse";
            clsColor = "ahead-icon";
        } else if (rank <= 0.75) {  // third quartile - cycle
            benchmarkText = S.getLocaleText("widgets.peerBenchmarkWidget.slowFinisher");
            iconClassName = "icon-cycle";
            clsColor = "behind-icon";
        } else { // fourth quartile - snail
            benchmarkText = S.getLocaleText("widgets.peerBenchmarkWidget.verySlowFinisher");
            iconClassName = "icon-snail";
            clsColor = "behind-icon";
        }

        var iconCtrClassName = "benchmark-icon not-themed " + clsColor;
        return (
            <div className={"peer-benchmark-widget " + this.props.ctrCls}>
                <AppIcon ctrCls={iconCtrClassName} iconCls={iconClassName}/>
                {/*<span className={"peers-benchmark"}>{peersToShow}</span>
                 <span className={"peers-count"}>{"{0} {1} {2}".format(S.getLocaleText("common.of"),
                 this.props.peersCount, benchmarkText)}</span>*/}
                <span className={"peers-count"}>{benchmarkText}</span>
            </div>
        );

    }
});
