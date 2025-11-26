Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.VirtualizedList = React.createClass({
    propTypes: {
        listItem: React.PropTypes.func.isRequired,
        listData: React.PropTypes.array.isRequired,
        parentId: React.PropTypes.string,
        maxHeight: React.PropTypes.number,
        rowClassName: React.PropTypes.string,
        overscanRowCount: React.PropTypes.number
    },

    getDefaultProps: function() {
        return {
            /**
             * Number of rows to render above/below the visible bounds of the list.
             * These rows can help for smoother scrolling on touch devices.
             */
            overscanRowCount: 10,
            /**
             * List item classname for assign style to virtualized list item.
             * If we use :nth-child(odd) kind of styles we can use this else not required.
             */
            rowClassName: '',
            /**
             * We need to add parent element with fixed height.
             * If we don't have parent div with fixed height as pixel(number) then we need this else we use "maxHeight".
             * Because view port needed fixed height to determines how many actual rows are rendered.
             */
            parentId: '',
            /**
             * If we have fixed height as number then we can use this instead of "parentId".
             */
            maxHeight: 0
        }
    },

    getInitialState: function() {
        return {
            maxHeight: this.props.maxHeight
        }
    },

    componentDidMount: function() {
        if (this.props.parentId !== '') {
            var height = document.getElementById(this.props.parentId).offsetHeight;
            this.setState({
                maxHeight: height
            });
        }
    },

    cache: new Virtualized.CellMeasurerCache({
        defaultHeight: 50,
        fixedWidth: true
    }),

    render: function () {
        var me = this;

        function rowHeight(index) {
            return me.calculateRowHeight(index, me.cache)
        }

        return (
            <Virtualized.AutoSizer
                disableHeight={true}>
                {function (autoSizerProps) {
                    return <Virtualized.List
                        deferredMeasurementCache={me.cache}
                        height={me.state.maxHeight}
                        rowCount={me.props.listData.length}
                        rowHeight={rowHeight}
                        rowRenderer={me.renderListItem}
                        width={autoSizerProps.width}
                        overscanRowCount={me.props.overscanRowCount}
                    />
                }}
            </Virtualized.AutoSizer>
        )
    },

    renderListItem: function (optionProps) {
        var option = this.props.listData[optionProps.index];
        var me = this;
        return (
            <Virtualized.CellMeasurer
                cache={this.cache}
                columnIndex={0}
                key={optionProps.key}
                parent={optionProps.parent}
                rowIndex={optionProps.index}
            >
                {function (cellMeasurerProps) {
                    return (<div ref={cellMeasurerProps.registerChild} style={optionProps.style}
                                 className={me.props.rowClassName}>
                        {me.props.listItem(option, optionProps.index)}
                    </div>)
                }}
            </Virtualized.CellMeasurer>
        )
    },

    calculateRowHeight: function (index, cache) {
        var rowHeight = cache.rowHeight(index);
        if (rowHeight < cache.defaultHeight) {
            return cache.defaultHeight;
        }
        return rowHeight;
    },
});
