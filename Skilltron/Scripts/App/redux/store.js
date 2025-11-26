import {applyMiddleware, createStore} from "redux";
import thunk from 'redux-thunk'
import rootReducers from "./reducers/rootReducers";
import {composeWithDevTools} from "redux-devtools-extension";

const middleware = applyMiddleware(thunk)
const composeEnhancer = composeWithDevTools(middleware)

const store = createStore(rootReducers, composeEnhancer);

export default store;
