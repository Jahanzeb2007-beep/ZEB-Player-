//! ZEB Adaptive brain. See policy.rs for the decision logic and ffi.rs for the C ABI.
#![forbid(unsafe_op_in_unsafe_fn)]

pub mod ffi;
pub mod governor;
pub mod policy;
pub mod signals;
pub mod socdb;
pub mod wire;
