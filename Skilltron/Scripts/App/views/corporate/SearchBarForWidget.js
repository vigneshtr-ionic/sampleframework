import React, {Component, PropTypes} from 'react';
import DisprzSearchbar from '../../components/disprz-components/SearchBar/DisprzSearchBar';

class SearchBarForWidget extends Component {

    constructor(props) {
        super(props);
        this.state = {
            searchText: ""
        }
    }

    clearSearch = (e) => {
        this.setState({
            searchText: ""
        }, function () {
            this.props.triggerSearch();
        });
    }

    setSearchText = (e) => {
        var value = e.currentTarget.value;
        this.setState({
            searchText: value
        });
    }

    render() {
        return (
            <DisprzSearchbar
                    ctrCls={this.props.ctrCls}
                    uniqueId={1740467661958}
                    onChange={this.setSearchText}
                    onClear={this.clearSearch}
                    onSearch={this.props.triggerSearch}
                    value={this.state.searchText}/>
        )
    }

}

SearchBarForWidget.propTypes = {
    triggerSearch: PropTypes.func,
    ctrCls: PropTypes.string
}

SearchBarForWidget.defaultProps = {
    triggerSearch: Utils.emptyFn,
    ctrCls: ""
}

export default SearchBarForWidget;