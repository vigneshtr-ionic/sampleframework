Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document");

SkilltronUI.view.document.DocumentViewershipLegend = React.createClass({
    render: function () {
        var legendItems = this.getLegendItems();
        var legendRenderItems = legendItems.map(function (legendItem, index) {
            return (
                <div className="analytics-legend" key={index}>
                    <div className={S.getLocaleText("documentActivityView.learnerAnalyticsView.viewershipLegend.legend").format(legendItem.cssClass)}>
                    </div>
                    <div className="text-container"> {legendItem.text}  </div>
                </div>)
        });

        return (
            <div className="col-xs-12 col-md-9 analytics-legend-container">
                {legendRenderItems}
            </div>);
    },

    getLegendItems: function () {
        var legendItems = [];
        legendItems.push({
            cssClass: 'level-5',
            text: '> 3 {0}'.format(S.getLocaleText("common.minutes"))
        });
        legendItems.push({
            cssClass: 'level-4',
            text: '2 - 3 {0}'.format(S.getLocaleText("common.minutes"))
        });
        legendItems.push({
            cssClass: 'level-3',
            text: ' 1 - 2 {0}'.format(S.getLocaleText("common.minutes"))
        });
        legendItems.push({
            cssClass: 'level-2',
            text: '20 - 60 {0}'.format(S.getLocaleText("common.seconds"))
        });
        legendItems.push({
            cssClass: 'level-1',
            text: '0 - 20 {0}'.format(S.getLocaleText("common.seconds"))
        });

        return legendItems;
    }
});

